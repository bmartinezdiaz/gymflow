import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/default_data.dart';
import '../models/gym_models.dart';
import '../services/google_sheets_service.dart';
import '../services/web_bridge.dart';
import '../utils/formatters.dart';
import '../utils/password_hasher.dart';

class WorkoutSummaryResult {
  final WorkoutSession session;
  final List<String> newPRExerciseNames;

  const WorkoutSummaryResult({
    required this.session,
    required this.newPRExerciseNames,
  });
}

class AuthResult {
  final bool ok;
  final String? error;

  const AuthResult.success()
      : ok = true,
        error = null;

  const AuthResult.failure(this.error) : ok = false;
}

class GymStore extends ChangeNotifier {
  static const _kUsers = 'gymflow_users_v1';
  static const _kActiveUserId = 'gymflow_active_user_id_v1';

  // Legacy keys (before multi-user auth) to auto-migrate for the first user
  static const _kLegacyExercises = 'gymflow_exercises_v1';
  static const _kLegacyRoutines = 'gymflow_routines_v1';
  static const _kLegacySessions = 'gymflow_sessions_v1';
  static const _kLegacyMetrics = 'gymflow_metrics_v1';
  static const _kLegacySettings = 'gymflow_settings_v1';
  static const _kLegacySyncConfig = 'gymflow_sync_config_v1';
  static const _kLegacyActiveDraft = 'gymflow_active_draft_v1';

  final GoogleSheetsService _sheetsService = GoogleSheetsService();

  bool _initialized = false;
  bool get initialized => _initialized;

  // Auth state
  List<AppUser> _users = [];
  AppUser? _currentUser;

  List<AppUser> get users => List.unmodifiable(_users);
  AppUser? get currentUser => _currentUser;
  bool get hasRegisteredUsers => _users.isNotEmpty;
  bool get isAuthenticated => _currentUser != null;

  List<Exercise> _exercises = [];
  List<RoutineTemplate> _routines = [];
  List<WorkoutSession> _sessions = [];
  List<BodyMetric> _metrics = [];
  AppSettings _settings = const AppSettings();
  GoogleSyncConfig _syncConfig = const GoogleSyncConfig();

  WorkoutSession? _activeWorkout;
  Timer? _workoutClockTimer;

  // Rest timer state
  int _restRemainingSeconds = 0;
  int _restTotalSeconds = 0;
  bool _restRunning = false;
  Timer? _restTimer;

  // Sync state
  bool _isSyncing = false;
  String? _lastSyncMessage;
  String? _lastSyncError;

  List<Exercise> get exercises => List.unmodifiable(_exercises);
  List<RoutineTemplate> get routines => List.unmodifiable(_routines);
  List<WorkoutSession> get sessions => List.unmodifiable(_sessions);
  List<BodyMetric> get metrics => List.unmodifiable(_metrics);
  AppSettings get settings => _settings;
  GoogleSyncConfig get syncConfig => _syncConfig;
  WorkoutSession? get activeWorkout => _activeWorkout;

  int get restRemainingSeconds => _restRemainingSeconds;
  int get restTotalSeconds => _restTotalSeconds;
  bool get isRestRunning => _restRunning;
  double get restProgress => _restTotalSeconds > 0
      ? (_restRemainingSeconds / _restTotalSeconds).clamp(0.0, 1.0)
      : 0.0;

  bool get isSyncing => _isSyncing;
  bool get isGoogleSessionActive => _sheetsService.hasValidToken;
  String? get lastSyncMessage => _lastSyncMessage;
  String? get lastSyncError => _lastSyncError;

  int get pendingSyncCount =>
      _sessions.where((s) => !s.syncedToSheets).length +
      _metrics.where((m) => !m.syncedToSheets).length;

  int get activeElapsedSeconds {
    if (_activeWorkout == null) return 0;
    return DateTime.now().difference(_activeWorkout!.startedAt).inSeconds;
  }

  String _uid(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  String _userKey(String userId, String suffix) => 'gymflow_u_${userId}_$suffix';

  Future<void> init() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();

    final usersRaw = prefs.getString(_kUsers);
    if (usersRaw != null) {
      _users = (jsonDecode(usersRaw) as List)
          .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final savedActiveId = prefs.getString(_kActiveUserId);
    if (savedActiveId != null) {
      for (final u in _users) {
        if (u.id == savedActiveId) {
          _currentUser = u;
          break;
        }
      }
    }

    if (_currentUser != null) {
      await _loadUserData(prefs, _currentUser!.id);
    }

    _initialized = true;
    notifyListeners();
  }

  // ---- Authentication ----
  Future<AuthResult> registerUser({
    required String name,
    required String email,
    required String password,
    bool rememberSession = true,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.length < 2) {
      return const AuthResult.failure('Escribe tu nombre (mínimo 2 caracteres).');
    }
    if (cleanEmail.length < 3) {
      return const AuthResult.failure('Ingresa un correo o usuario válido.');
    }
    if (password.length < 4) {
      return const AuthResult.failure(
          'La contraseña debe tener al menos 4 caracteres.');
    }

    final exists = _users.any((u) => u.email.toLowerCase() == cleanEmail);
    if (exists) {
      return const AuthResult.failure(
          'Ya existe una cuenta registrada con ese usuario/correo.');
    }

    final isFirstUser = _users.isEmpty;
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(password, salt);

    final user = AppUser(
      id: _uid('usr'),
      name: cleanName,
      email: cleanEmail,
      passwordSalt: salt,
      passwordHash: hash,
      createdAt: DateTime.now(),
    );

    _users = [..._users, user];
    _currentUser = user;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kUsers,
      jsonEncode(_users.map((u) => u.toJson()).toList()),
    );
    if (rememberSession) {
      await prefs.setString(_kActiveUserId, user.id);
    } else {
      await prefs.remove(_kActiveUserId);
    }

    // Migrate any pre-auth local data to the first user automatically
    if (isFirstUser) {
      await _migrateLegacyDataIfAny(prefs, user.id);
    }
    await _loadUserData(prefs, user.id);
    await _persist();

    notifyListeners();
    return const AuthResult.success();
  }

  Future<AuthResult> login({
    required String email,
    required String password,
    bool rememberSession = true,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return const AuthResult.failure('Ingresa tu usuario/correo y contraseña.');
    }

    AppUser? matched;
    for (final u in _users) {
      if (u.email.toLowerCase() == cleanEmail ||
          u.name.toLowerCase() == cleanEmail) {
        matched = u;
        break;
      }
    }

    if (matched == null ||
        !PasswordHasher.verify(password, matched.passwordSalt, matched.passwordHash)) {
      return const AuthResult.failure('Usuario o contraseña incorrectos.');
    }

    _currentUser = matched;
    final prefs = await SharedPreferences.getInstance();
    if (rememberSession) {
      await prefs.setString(_kActiveUserId, matched.id);
    } else {
      await prefs.remove(_kActiveUserId);
    }

    await _loadUserData(prefs, matched.id);
    notifyListeners();
    return const AuthResult.success();
  }

  Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return const AuthResult.failure('No hay sesión activa.');
    }
    if (!PasswordHasher.verify(
        currentPassword, user.passwordSalt, user.passwordHash)) {
      return const AuthResult.failure('La contraseña actual no coincide.');
    }
    if (newPassword.length < 4) {
      return const AuthResult.failure(
          'La nueva contraseña debe tener al menos 4 caracteres.');
    }

    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(newPassword, salt);
    final updated = user.copyWith(passwordSalt: salt, passwordHash: hash);

    _users = _users.map((u) => u.id == user.id ? updated : u).toList();
    _currentUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kUsers,
      jsonEncode(_users.map((u) => u.toJson()).toList()),
    );
    notifyListeners();
    return const AuthResult.success();
  }

  Future<void> logout() async {
    _workoutClockTimer?.cancel();
    _restTimer?.cancel();
    _restRunning = false;
    _restRemainingSeconds = 0;
    _restTotalSeconds = 0;
    _activeWorkout = null;
    _currentUser = null;
    _lastSyncMessage = null;
    _lastSyncError = null;
    await _sheetsService.disconnect();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kActiveUserId);
    notifyListeners();
  }

  Future<void> _migrateLegacyDataIfAny(
    SharedPreferences prefs,
    String userId,
  ) async {
    final pairs = [
      (_kLegacyExercises, _userKey(userId, 'exercises')),
      (_kLegacyRoutines, _userKey(userId, 'routines')),
      (_kLegacySessions, _userKey(userId, 'sessions')),
      (_kLegacyMetrics, _userKey(userId, 'metrics')),
      (_kLegacySettings, _userKey(userId, 'settings')),
      (_kLegacySyncConfig, _userKey(userId, 'sync_config')),
      (_kLegacyActiveDraft, _userKey(userId, 'active_draft')),
    ];
    for (final (oldKey, newKey) in pairs) {
      final val = prefs.getString(oldKey);
      if (val != null && prefs.getString(newKey) == null) {
        await prefs.setString(newKey, val);
      }
    }
  }

  Future<void> _loadUserData(SharedPreferences prefs, String userId) async {
    _workoutClockTimer?.cancel();
    _restTimer?.cancel();
    _restRunning = false;
    _restRemainingSeconds = 0;
    _restTotalSeconds = 0;
    _activeWorkout = null;

    final exRaw = prefs.getString(_userKey(userId, 'exercises'));
    if (exRaw != null) {
      _exercises = (jsonDecode(exRaw) as List).map((e) {
        final ex = Exercise.fromJson(e as Map<String, dynamic>);
        if (ex.instructions.isEmpty) {
          final defInstr = DefaultData.instructionsFor(ex.id);
          if (defInstr.isNotEmpty) return ex.copyWith(instructions: defInstr);
        }
        return ex;
      }).toList();
    } else {
      _exercises = DefaultData.exercises();
    }

    final rtRaw = prefs.getString(_userKey(userId, 'routines'));
    if (rtRaw != null) {
      _routines = (jsonDecode(rtRaw) as List)
          .map((e) => RoutineTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      _routines = DefaultData.starterRoutines();
    }

    final ssRaw = prefs.getString(_userKey(userId, 'sessions'));
    if (ssRaw != null) {
      _sessions = (jsonDecode(ssRaw) as List)
          .map((e) => WorkoutSession.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    } else {
      _sessions = [];
    }

    final mtRaw = prefs.getString(_userKey(userId, 'metrics'));
    if (mtRaw != null) {
      _metrics = (jsonDecode(mtRaw) as List)
          .map((e) => BodyMetric.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } else {
      _metrics = [];
    }

    final stRaw = prefs.getString(_userKey(userId, 'settings'));
    _settings = stRaw != null
        ? AppSettings.fromJson(jsonDecode(stRaw) as Map<String, dynamic>)
        : const AppSettings();

    final scRaw = prefs.getString(_userKey(userId, 'sync_config'));
    _syncConfig = scRaw != null
        ? GoogleSyncConfig.fromJson(jsonDecode(scRaw) as Map<String, dynamic>)
        : const GoogleSyncConfig();

    final draftRaw = prefs.getString(_userKey(userId, 'active_draft'));
    if (draftRaw != null) {
      try {
        _activeWorkout = WorkoutSession.fromJson(
            jsonDecode(draftRaw) as Map<String, dynamic>);
        _startWorkoutClock();
      } catch (_) {}
    }
  }

  Future<void> _persist() async {
    final user = _currentUser;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _userKey(user.id, 'exercises'),
      jsonEncode(_exercises.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _userKey(user.id, 'routines'),
      jsonEncode(_routines.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _userKey(user.id, 'sessions'),
      jsonEncode(_sessions.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _userKey(user.id, 'metrics'),
      jsonEncode(_metrics.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _userKey(user.id, 'settings'),
      jsonEncode(_settings.toJson()),
    );
    await prefs.setString(
      _userKey(user.id, 'sync_config'),
      jsonEncode(_syncConfig.toJson()),
    );
    if (_activeWorkout != null) {
      await prefs.setString(
        _userKey(user.id, 'active_draft'),
        jsonEncode(_activeWorkout!.toJson()),
      );
    } else {
      await prefs.remove(_userKey(user.id, 'active_draft'));
    }
  }

  Exercise? findExerciseById(String id) {
    for (final ex in _exercises) {
      if (ex.id == id) return ex;
    }
    return null;
  }

  // ---- Exercise Library ----
  Future<Exercise> addCustomExercise({
    required String name,
    required MuscleGroup muscleGroup,
    String equipment = 'Libre',
    String? imageUrl,
    String instructions = '',
  }) async {
    final cleanUrl = imageUrl?.trim();
    final ex = Exercise(
      id: _uid('ex'),
      name: name.trim(),
      muscleGroup: muscleGroup,
      equipment: equipment.trim().isEmpty ? 'Libre' : equipment.trim(),
      isCustom: true,
      imageUrl: (cleanUrl == null || cleanUrl.isEmpty) ? null : cleanUrl,
      instructions: instructions.trim(),
    );
    _exercises = [ex, ..._exercises];
    notifyListeners();
    await _persist();
    return ex;
  }

  Future<void> updateExerciseDetails(
    String exerciseId, {
    String? imageUrl,
    String? instructions,
  }) async {
    _exercises = _exercises.map((ex) {
      if (ex.id != exerciseId) return ex;
      final cleanUrl = imageUrl?.trim();
      return Exercise(
        id: ex.id,
        name: ex.name,
        muscleGroup: ex.muscleGroup,
        equipment: ex.equipment,
        isCustom: ex.isCustom,
        imageUrl: cleanUrl == null
            ? ex.imageUrl
            : (cleanUrl.isEmpty ? null : cleanUrl),
        instructions: instructions ?? ex.instructions,
      );
    }).toList();
    notifyListeners();
    await _persist();
  }

  // ---- Routine Templates ----
  Future<void> saveRoutine(RoutineTemplate template) async {
    final idx = _routines.indexWhere((r) => r.id == template.id);
    if (idx >= 0) {
      _routines = List.of(_routines)..[idx] = template;
    } else {
      _routines = [template, ..._routines];
    }
    notifyListeners();
    await _persist();
  }

  Future<void> deleteRoutine(String id) async {
    _routines = _routines.where((r) => r.id != id).toList();
    notifyListeners();
    await _persist();
  }

  Future<void> duplicateRoutine(RoutineTemplate source) async {
    final copy = source.copyWith(
      id: _uid('rt'),
      name: '${source.name} (Copia)',
      createdAt: DateTime.now(),
    );
    _routines = [copy, ..._routines];
    notifyListeners();
    await _persist();
  }

  // ---- Previous Performance & Analytics ----
  LoggedExercise? getLastPerformanceForExercise(String exerciseId) {
    for (final session in _sessions) {
      for (final ex in session.exercises) {
        if (ex.exerciseId == exerciseId && ex.completedSetsCount > 0) {
          return ex;
        }
      }
    }
    return null;
  }

  SetEntry? getPreviousSet(String exerciseId, int setIndex) {
    final last = getLastPerformanceForExercise(exerciseId);
    if (last == null) return null;
    final completed = last.sets.where((s) => s.completed).toList();
    if (completed.isEmpty) return null;
    if (setIndex < completed.length) return completed[setIndex];
    return completed.last;
  }

  List<ExercisePR> getPersonalRecords() {
    final map = <String, ExercisePR>{};
    for (final session in _sessions) {
      for (final ex in session.exercises) {
        for (final set
            in ex.sets.where((s) => s.completed && s.weight > 0 && s.reps > 0)) {
          final current = map[ex.exerciseId];
          final candidate1RM = set.estimated1RM;
          if (current == null ||
              set.weight > current.maxWeight ||
              (set.weight == current.maxWeight &&
                  set.reps > current.repsAtMaxWeight)) {
            map[ex.exerciseId] = ExercisePR(
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
              muscleGroup: ex.muscleGroup,
              maxWeight: set.weight,
              repsAtMaxWeight: set.reps,
              estimated1RM: candidate1RM > (current?.estimated1RM ?? 0)
                  ? candidate1RM
                  : (current?.estimated1RM ?? candidate1RM),
              date: session.startedAt,
            );
          } else if (candidate1RM > current.estimated1RM) {
            map[ex.exerciseId] = ExercisePR(
              exerciseId: current.exerciseId,
              exerciseName: current.exerciseName,
              muscleGroup: current.muscleGroup,
              maxWeight: current.maxWeight,
              repsAtMaxWeight: current.repsAtMaxWeight,
              estimated1RM: candidate1RM,
              date: current.date,
            );
          }
        }
      }
    }
    final list = map.values.toList()
      ..sort((a, b) => b.estimated1RM.compareTo(a.estimated1RM));
    return list;
  }

  List<ExerciseProgressPoint> getExerciseHistory(String exerciseId) {
    final points = <ExerciseProgressPoint>[];
    final ordered = List.of(_sessions)
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    for (final session in ordered) {
      for (final ex in session.exercises) {
        if (ex.exerciseId != exerciseId) continue;
        final completed =
            ex.sets.where((s) => s.completed && s.reps > 0).toList();
        if (completed.isEmpty) continue;
        double maxW = 0;
        double max1RM = 0;
        int bestReps = 0;
        double vol = 0;
        for (final s in completed) {
          vol += s.volume;
          if (s.weight > maxW) {
            maxW = s.weight;
            bestReps = s.reps;
          }
          if (s.estimated1RM > max1RM) max1RM = s.estimated1RM;
        }
        points.add(ExerciseProgressPoint(
          date: session.startedAt,
          maxWeight: maxW,
          estimated1RM: max1RM,
          totalVolume: vol,
          bestReps: bestReps,
        ));
      }
    }
    return points;
  }

  int get workoutsThisWeek {
    final now = DateTime.now();
    final startOfWeek = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return _sessions.where((s) => !s.startedAt.isBefore(startOfWeek)).length;
  }

  int get currentStreakWeeks {
    if (_sessions.isEmpty) return 0;
    final weekKeys = <String>{};
    for (final s in _sessions) {
      final monday =
          DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day)
              .subtract(Duration(days: s.startedAt.weekday - 1));
      weekKeys.add(Formatters.isoDate(monday));
    }
    int streak = 0;
    final cursor = DateTime.now();
    var monday = DateTime(cursor.year, cursor.month, cursor.day)
        .subtract(Duration(days: cursor.weekday - 1));
    if (!weekKeys.contains(Formatters.isoDate(monday))) {
      monday = monday.subtract(const Duration(days: 7));
    }
    while (weekKeys.contains(Formatters.isoDate(monday))) {
      streak++;
      monday = monday.subtract(const Duration(days: 7));
    }
    return streak;
  }

  // ---- Active Workout Flow ----
  Future<void> startWorkoutFromRoutine(RoutineTemplate routine) async {
    final loggedExercises = <LoggedExercise>[];
    for (final re in routine.exercises) {
      final ex = findExerciseById(re.exerciseId);
      if (ex == null) continue;
      final sets = List.generate(re.targetSets, (i) {
        final prev = getPreviousSet(ex.id, i);
        return SetEntry(
          setNumber: i + 1,
          weight: prev?.weight ?? 0,
          reps: prev?.reps ?? 10,
          completed: false,
        );
      });
      loggedExercises.add(LoggedExercise(
        exerciseId: ex.id,
        exerciseName: ex.name,
        muscleGroup: ex.muscleGroup,
        restSeconds: re.restSeconds,
        sets: sets,
      ));
    }

    _activeWorkout = WorkoutSession(
      id: _uid('ws'),
      routineId: routine.id,
      routineName: routine.name,
      startedAt: DateTime.now(),
      exercises: loggedExercises,
    );
    _startWorkoutClock();
    notifyListeners();
    await _persist();
  }

  Future<void> startFreeWorkout({String title = 'Entreno Libre'}) async {
    _activeWorkout = WorkoutSession(
      id: _uid('ws'),
      routineId: null,
      routineName: title,
      startedAt: DateTime.now(),
      exercises: const [],
    );
    _startWorkoutClock();
    notifyListeners();
    await _persist();
  }

  void _startWorkoutClock() {
    _workoutClockTimer?.cancel();
    _workoutClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_activeWorkout != null) notifyListeners();
    });
  }

  Future<void> addExerciseToActiveWorkout(Exercise exercise) async {
    if (_activeWorkout == null) return;
    final prev = getPreviousSet(exercise.id, 0);
    final newEx = LoggedExercise(
      exerciseId: exercise.id,
      exerciseName: exercise.name,
      muscleGroup: exercise.muscleGroup,
      restSeconds: _settings.defaultRestSeconds,
      sets: [
        SetEntry(
          setNumber: 1,
          weight: prev?.weight ?? 0,
          reps: prev?.reps ?? 10,
        ),
        SetEntry(
          setNumber: 2,
          weight: prev?.weight ?? 0,
          reps: prev?.reps ?? 10,
        ),
        SetEntry(
          setNumber: 3,
          weight: prev?.weight ?? 0,
          reps: prev?.reps ?? 10,
        ),
      ],
    );
    _activeWorkout = _activeWorkout!.copyWith(
      exercises: [..._activeWorkout!.exercises, newEx],
    );
    notifyListeners();
    await _persist();
  }

  Future<void> removeExerciseFromActiveWorkout(int exerciseIndex) async {
    if (_activeWorkout == null) return;
    final list = List.of(_activeWorkout!.exercises)..removeAt(exerciseIndex);
    _activeWorkout = _activeWorkout!.copyWith(exercises: list);
    notifyListeners();
    await _persist();
  }

  Future<void> addSetToActiveExercise(int exerciseIndex) async {
    if (_activeWorkout == null) return;
    final exList = List.of(_activeWorkout!.exercises);
    final ex = exList[exerciseIndex];
    final lastSet = ex.sets.isNotEmpty ? ex.sets.last : null;
    final newSet = SetEntry(
      setNumber: ex.sets.length + 1,
      weight: lastSet?.weight ?? 0,
      reps: lastSet?.reps ?? 10,
    );
    exList[exerciseIndex] = ex.copyWith(sets: [...ex.sets, newSet]);
    _activeWorkout = _activeWorkout!.copyWith(exercises: exList);
    notifyListeners();
    await _persist();
  }

  Future<void> removeSetFromActiveExercise(
      int exerciseIndex, int setIndex) async {
    if (_activeWorkout == null) return;
    final exList = List.of(_activeWorkout!.exercises);
    final ex = exList[exerciseIndex];
    if (ex.sets.length <= 1) return;
    final updatedSets = List.of(ex.sets)..removeAt(setIndex);
    final renumbered = [
      for (int i = 0; i < updatedSets.length; i++)
        updatedSets[i].copyWith(setNumber: i + 1),
    ];
    exList[exerciseIndex] = ex.copyWith(sets: renumbered);
    _activeWorkout = _activeWorkout!.copyWith(exercises: exList);
    notifyListeners();
    await _persist();
  }

  Future<void> updateActiveSet(
    int exerciseIndex,
    int setIndex, {
    double? weight,
    int? reps,
    bool? completed,
    String? note,
  }) async {
    if (_activeWorkout == null) return;
    final exList = List.of(_activeWorkout!.exercises);
    final ex = exList[exerciseIndex];
    final sets = List.of(ex.sets);
    final current = sets[setIndex];
    final nextCompleted = completed ?? current.completed;
    final justCompleted = !current.completed && nextCompleted;

    sets[setIndex] = current.copyWith(
      weight: weight != null ? (weight < 0 ? 0 : weight) : current.weight,
      reps: reps != null ? (reps < 0 ? 0 : reps) : current.reps,
      completed: nextCompleted,
      note: note ?? current.note,
    );
    exList[exerciseIndex] = ex.copyWith(sets: sets);
    _activeWorkout = _activeWorkout!.copyWith(exercises: exList);

    if (justCompleted) {
      WebBridge.vibrateShort();
      if (_settings.autoStartRestTimer) {
        startRestTimer(ex.restSeconds);
      }
    }

    notifyListeners();
    await _persist();
  }

  Future<void> updateActiveWorkoutRest(
      int exerciseIndex, int restSeconds) async {
    if (_activeWorkout == null) return;
    final exList = List.of(_activeWorkout!.exercises);
    exList[exerciseIndex] =
        exList[exerciseIndex].copyWith(restSeconds: restSeconds);
    _activeWorkout = _activeWorkout!.copyWith(exercises: exList);
    notifyListeners();
    await _persist();
  }

  Future<void> updateActiveWorkoutMeta(
      {String? routineName, String? notes}) async {
    if (_activeWorkout == null) return;
    _activeWorkout = _activeWorkout!.copyWith(
      routineName: routineName ?? _activeWorkout!.routineName,
      notes: notes ?? _activeWorkout!.notes,
    );
    notifyListeners();
    await _persist();
  }

  Future<void> cancelActiveWorkout() async {
    _workoutClockTimer?.cancel();
    stopRestTimer();
    _activeWorkout = null;
    notifyListeners();
    await _persist();
  }

  Future<WorkoutSummaryResult?> finishActiveWorkout() async {
    if (_activeWorkout == null) return null;
    final oldPRs = {for (final pr in getPersonalRecords()) pr.exerciseId: pr};

    final now = DateTime.now();
    final filteredExercises = _activeWorkout!.exercises
        .where((ex) => ex.completedSetsCount > 0)
        .toList();

    final finished = _activeWorkout!.copyWith(
      finishedAt: now,
      durationSeconds: now.difference(_activeWorkout!.startedAt).inSeconds,
      exercises: filteredExercises,
      syncedToSheets: false,
    );

    final newPRs = <String>[];
    for (final ex in finished.exercises) {
      final prevPR = oldPRs[ex.exerciseId];
      double bestWeight = 0;
      double best1RM = 0;
      for (final s in ex.sets.where((s) => s.completed && s.weight > 0)) {
        if (s.weight > bestWeight) bestWeight = s.weight;
        if (s.estimated1RM > best1RM) best1RM = s.estimated1RM;
      }
      if (bestWeight > 0 &&
          (prevPR == null ||
              bestWeight > prevPR.maxWeight ||
              best1RM > prevPR.estimated1RM + 0.5)) {
        newPRs.add(ex.exerciseName);
      }
    }

    _sessions = [finished, ..._sessions];
    _workoutClockTimer?.cancel();
    stopRestTimer();
    _activeWorkout = null;
    notifyListeners();
    await _persist();

    if (_syncConfig.autoSync &&
        _syncConfig.clientId.isNotEmpty &&
        _sheetsService.hasValidToken) {
      unawaited(syncWithGoogleSheets());
    }

    return WorkoutSummaryResult(session: finished, newPRExerciseNames: newPRs);
  }

  Future<void> deleteSession(String id) async {
    _sessions = _sessions.where((s) => s.id != id).toList();
    notifyListeners();
    await _persist();
  }

  // ---- Rest Timer ----
  void startRestTimer(int seconds) {
    _restTimer?.cancel();
    _restTotalSeconds = seconds < 5 ? 5 : seconds;
    _restRemainingSeconds = _restTotalSeconds;
    _restRunning = true;
    notifyListeners();

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restRemainingSeconds <= 1) {
        timer.cancel();
        _restRemainingSeconds = 0;
        _restRunning = false;
        if (_settings.soundEnabled) {
          WebBridge.playRestFinishedChime();
        }
        notifyListeners();
      } else {
        _restRemainingSeconds--;
        notifyListeners();
      }
    });
  }

  void adjustRestTimer(int deltaSeconds) {
    if (!_restRunning) return;
    _restRemainingSeconds = (_restRemainingSeconds + deltaSeconds).clamp(0, 600);
    if (_restRemainingSeconds > _restTotalSeconds) {
      _restTotalSeconds = _restRemainingSeconds;
    }
    if (_restRemainingSeconds == 0) {
      stopRestTimer();
    } else {
      notifyListeners();
    }
  }

  void stopRestTimer() {
    _restTimer?.cancel();
    _restRunning = false;
    _restRemainingSeconds = 0;
    _restTotalSeconds = 0;
    notifyListeners();
  }

  // ---- Body Metrics ----
  Future<void> addBodyMetric({
    required double weight,
    DateTime? date,
    double? bodyFatPercent,
    double? waistCm,
    double? chestCm,
    double? armCm,
    double? thighCm,
    String notes = '',
  }) async {
    final metric = BodyMetric(
      id: _uid('bm'),
      date: date ?? DateTime.now(),
      weight: weight,
      bodyFatPercent: bodyFatPercent,
      waistCm: waistCm,
      chestCm: chestCm,
      armCm: armCm,
      thighCm: thighCm,
      notes: notes.trim(),
      syncedToSheets: false,
    );
    _metrics = [metric, ..._metrics]..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    await _persist();

    if (_syncConfig.autoSync &&
        _syncConfig.clientId.isNotEmpty &&
        _sheetsService.hasValidToken) {
      unawaited(syncWithGoogleSheets());
    }
  }

  Future<void> deleteBodyMetric(String id) async {
    _metrics = _metrics.where((m) => m.id != id).toList();
    notifyListeners();
    await _persist();
  }

  // ---- Settings & Google Sync ----
  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    notifyListeners();
    await _persist();
  }

  Future<void> updateSyncConfig(GoogleSyncConfig next) async {
    _syncConfig = next;
    _lastSyncError = null;
    notifyListeners();
    await _persist();
  }

  Future<bool> syncWithGoogleSheets({bool forceConsent = false}) async {
    if (_isSyncing) return false;
    if (_syncConfig.clientId.trim().isEmpty) {
      _lastSyncError = 'Ingresa tu Google OAuth Client ID antes de conectar.';
      notifyListeners();
      return false;
    }

    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final result = await _sheetsService.syncAll(
        config: _syncConfig,
        sessions: _sessions,
        metrics: _metrics,
        routines: _routines,
        exercises: _exercises,
        personalRecords: getPersonalRecords(),
        weightUnit: _settings.weightUnit,
        forceConsent: forceConsent,
      );

      _syncConfig = result.updatedConfig;
      final syncedS = result.syncedSessionIds.toSet();
      final syncedM = result.syncedMetricIds.toSet();
      _sessions = _sessions
          .map((s) =>
              syncedS.contains(s.id) ? s.copyWith(syncedToSheets: true) : s)
          .toList();
      _metrics = _metrics
          .map((m) =>
              syncedM.contains(m.id) ? m.copyWith(syncedToSheets: true) : m)
          .toList();

      _lastSyncMessage = result.message;
      _isSyncing = false;
      notifyListeners();
      await _persist();
      return true;
    } catch (e) {
      _lastSyncError = e.toString().replaceFirst('Exception: ', '');
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnectGoogle() async {
    await _sheetsService.disconnect();
    _lastSyncMessage = 'Sesión de Google desconectada.';
    _lastSyncError = null;
    notifyListeners();
  }

  // ---- Local CSV & JSON Export ----
  void exportWorkoutsCsv() {
    final buf = StringBuffer();
    buf.writeln(
        'Fecha,Hora,Rutina,Ejercicio,Grupo,Serie,Peso,Unidad,Reps,Volumen,1RM_Est,Notas');
    for (final s in _sessions) {
      for (final ex in s.exercises) {
        for (final set in ex.sets.where((st) => st.completed)) {
          final safeNotes = (set.note.isNotEmpty ? set.note : s.notes)
              .replaceAll('"', '""');
          buf.writeln(
            '${Formatters.isoDate(s.startedAt)},${Formatters.timeHHMM(s.startedAt)},'
            '"${s.routineName}","${ex.exerciseName}","${ex.muscleGroup.label}",'
            '${set.setNumber},${set.weight},${_settings.weightUnit},${set.reps},'
            '${set.volume.toStringAsFixed(1)},${set.estimated1RM.toStringAsFixed(1)},"$safeNotes"',
          );
        }
      }
    }
    WebBridge.downloadTextFile(
      filename: 'gymflow_registros_${Formatters.isoDate(DateTime.now())}.csv',
      content: buf.toString(),
      mimeType: 'text/csv;charset=utf-8',
    );
  }

  void exportJsonBackup() {
    final payload = {
      'exportedAt': DateTime.now().toIso8601String(),
      'user': _currentUser?.name,
      'settings': _settings.toJson(),
      'exercises': _exercises.map((e) => e.toJson()).toList(),
      'routines': _routines.map((e) => e.toJson()).toList(),
      'sessions': _sessions.map((e) => e.toJson()).toList(),
      'metrics': _metrics.map((e) => e.toJson()).toList(),
    };
    WebBridge.downloadTextFile(
      filename: 'gymflow_backup_${Formatters.isoDate(DateTime.now())}.json',
      content: const JsonEncoder.withIndent('  ').convert(payload),
      mimeType: 'application/json;charset=utf-8',
    );
  }

  @override
  void dispose() {
    _workoutClockTimer?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }
}
