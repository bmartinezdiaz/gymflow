import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gymflow/main.dart';
import 'package:gymflow/models/gym_models.dart';
import 'package:gymflow/state/gym_store.dart';
import 'package:gymflow/utils/password_hasher.dart';

void main() {
  testWidgets('First launch shows create-first-user auth screen and enters app',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const GymFlowApp());
    await tester.pumpAndSettle();

    expect(find.text('Configura tu primer usuario'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Tu nombre'),
      'Boris',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Correo o nombre de usuario'),
      'boris@gym.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Contraseña'),
      '1234',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Confirmar contraseña'),
      '1234',
    );

    final submitBtn = find.text('Crear usuario y entrar');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Hola, Boris'), findsOneWidget);
    expect(find.text('Empuje (Push)'), findsOneWidget);
  });

  test('PasswordHasher hashes with salt and verifies correctly', () {
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword('secreto123', salt);
    expect(hash, isNot('secreto123'));
    expect(PasswordHasher.verify('secreto123', salt, hash), isTrue);
    expect(PasswordHasher.verify('otraClave', salt, hash), isFalse);
  });

  test('GymStore handles auth lifecycle, workouts, and PR calculation', () async {
    SharedPreferences.setMockInitialValues({});
    final store = GymStore();
    await store.init();

    expect(store.isAuthenticated, isFalse);

    final reg = await store.registerUser(
      name: 'Boris',
      email: 'boris@test.com',
      password: 'miPassword',
    );
    expect(reg.ok, isTrue);
    expect(store.isAuthenticated, isTrue);
    expect(store.exercises.every((e) => e.instructions.isNotEmpty), isTrue);

    final push = store.routines.first;
    await store.startWorkoutFromRoutine(push);
    await store.updateActiveSet(0, 0, weight: 80, reps: 8, completed: true);
    final summary = await store.finishActiveWorkout();

    expect(summary, isNotNull);
    expect(summary!.session.totalVolume, 640);
    expect(store.getPersonalRecords().first.maxWeight, 80);

    await store.logout();
    expect(store.isAuthenticated, isFalse);

    final badLogin = await store.login(
      email: 'boris@test.com',
      password: 'wrong',
    );
    expect(badLogin.ok, isFalse);

    final goodLogin = await store.login(
      email: 'boris@test.com',
      password: 'miPassword',
    );
    expect(goodLogin.ok, isTrue);
    expect(store.sessions.length, 1);

    expect(
      const SetEntry(setNumber: 1, weight: 80, reps: 8).estimated1RM,
      greaterThan(100),
    );
    store.dispose();
  });
}
