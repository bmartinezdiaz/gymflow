import 'package:flutter/material.dart';

enum MuscleGroup {
  pecho('Pecho', Color(0xFF38BDF8), Icons.fitness_center_rounded),
  espalda('Espalda', Color(0xFF22C55E), Icons.accessibility_new_rounded),
  piernas('Piernas', Color(0xFFF59E0B), Icons.directions_run_rounded),
  hombros('Hombros', Color(0xFFA78BFA), Icons.sports_gymnastics_rounded),
  biceps('Bíceps', Color(0xFFFB7185), Icons.bolt_rounded),
  triceps('Tríceps', Color(0xFF2DD4BF), Icons.flash_on_rounded),
  core('Core / Abs', Color(0xFFF97316), Icons.shield_rounded),
  cardio('Cardio', Color(0xFFEC4899), Icons.favorite_rounded),
  otro('Otro', Color(0xFF94A3B8), Icons.more_horiz_rounded);

  const MuscleGroup(this.label, this.color, this.icon);
  final String label;
  final Color color;
  final IconData icon;

  static MuscleGroup fromName(String? name) {
    return MuscleGroup.values.firstWhere(
      (e) => e.name == name,
      orElse: () => MuscleGroup.otro,
    );
  }
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String passwordSalt;
  final String passwordHash;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordSalt,
    required this.passwordHash,
    required this.createdAt,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'GF';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  AppUser copyWith({
    String? name,
    String? email,
    String? passwordSalt,
    String? passwordHash,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'passwordSalt': passwordSalt,
        'passwordHash': passwordHash,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Atleta',
        email: (json['email'] as String?) ?? '',
        passwordSalt: (json['passwordSalt'] as String?) ?? '',
        passwordHash: (json['passwordHash'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}

class Exercise {
  final String id;
  final String name;
  final MuscleGroup muscleGroup;
  final String equipment;
  final bool isCustom;
  final String? imageUrl;
  final String instructions;

  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.equipment = 'Libre',
    this.isCustom = false,
    this.imageUrl,
    this.instructions = '',
  });

  Exercise copyWith({
    String? name,
    MuscleGroup? muscleGroup,
    String? equipment,
    String? imageUrl,
    String? instructions,
  }) {
    return Exercise(
      id: id,
      name: name ?? this.name,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      equipment: equipment ?? this.equipment,
      isCustom: isCustom,
      imageUrl: imageUrl ?? this.imageUrl,
      instructions: instructions ?? this.instructions,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'muscleGroup': muscleGroup.name,
        'equipment': equipment,
        'isCustom': isCustom,
        'imageUrl': imageUrl,
        'instructions': instructions,
      };

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'] as String,
        name: json['name'] as String,
        muscleGroup: MuscleGroup.fromName(json['muscleGroup'] as String?),
        equipment: (json['equipment'] as String?) ?? 'Libre',
        isCustom: (json['isCustom'] as bool?) ?? false,
        imageUrl: json['imageUrl'] as String?,
        instructions: (json['instructions'] as String?) ?? '',
      );
}

class RoutineExercise {
  final String exerciseId;
  final int targetSets;
  final String targetReps;
  final int restSeconds;

  const RoutineExercise({
    required this.exerciseId,
    this.targetSets = 3,
    this.targetReps = '8-12',
    this.restSeconds = 90,
  });

  RoutineExercise copyWith({
    String? exerciseId,
    int? targetSets,
    String? targetReps,
    int? restSeconds,
  }) {
    return RoutineExercise(
      exerciseId: exerciseId ?? this.exerciseId,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'targetSets': targetSets,
        'targetReps': targetReps,
        'restSeconds': restSeconds,
      };

  factory RoutineExercise.fromJson(Map<String, dynamic> json) =>
      RoutineExercise(
        exerciseId: json['exerciseId'] as String,
        targetSets: (json['targetSets'] as num?)?.toInt() ?? 3,
        targetReps: (json['targetReps'] as String?) ?? '8-12',
        restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 90,
      );
}

class RoutineTemplate {
  final String id;
  final String name;
  final String subtitle;
  final int accentValue;
  final List<RoutineExercise> exercises;
  final DateTime createdAt;

  const RoutineTemplate({
    required this.id,
    required this.name,
    this.subtitle = '',
    this.accentValue = 0xFF22C55E,
    required this.exercises,
    required this.createdAt,
  });

  Color get accentColor => Color(accentValue);

  RoutineTemplate copyWith({
    String? id,
    String? name,
    String? subtitle,
    int? accentValue,
    List<RoutineExercise>? exercises,
    DateTime? createdAt,
  }) {
    return RoutineTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      accentValue: accentValue ?? this.accentValue,
      exercises: exercises ?? this.exercises,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'accentValue': accentValue,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory RoutineTemplate.fromJson(Map<String, dynamic> json) =>
      RoutineTemplate(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: (json['subtitle'] as String?) ?? '',
        accentValue: (json['accentValue'] as num?)?.toInt() ?? 0xFF22C55E,
        exercises: ((json['exercises'] as List?) ?? const [])
            .map((e) => RoutineExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime.now(),
      );
}

class SetEntry {
  final int setNumber;
  final double weight;
  final int reps;
  final bool completed;
  final double? rpe;
  final String note;

  const SetEntry({
    required this.setNumber,
    required this.weight,
    required this.reps,
    this.completed = false,
    this.rpe,
    this.note = '',
  });

  double get volume => weight * reps;

  /// Epley estimated 1RM formula.
  double get estimated1RM {
    if (weight <= 0 || reps <= 0) return 0;
    if (reps == 1) return weight;
    return weight * (1 + reps / 30.0);
  }

  SetEntry copyWith({
    int? setNumber,
    double? weight,
    int? reps,
    bool? completed,
    double? rpe,
    String? note,
  }) {
    return SetEntry(
      setNumber: setNumber ?? this.setNumber,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      completed: completed ?? this.completed,
      rpe: rpe ?? this.rpe,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'setNumber': setNumber,
        'weight': weight,
        'reps': reps,
        'completed': completed,
        'rpe': rpe,
        'note': note,
      };

  factory SetEntry.fromJson(Map<String, dynamic> json) => SetEntry(
        setNumber: (json['setNumber'] as num?)?.toInt() ?? 1,
        weight: (json['weight'] as num?)?.toDouble() ?? 0,
        reps: (json['reps'] as num?)?.toInt() ?? 0,
        completed: (json['completed'] as bool?) ?? false,
        rpe: (json['rpe'] as num?)?.toDouble(),
        note: (json['note'] as String?) ?? '',
      );
}

class LoggedExercise {
  final String exerciseId;
  final String exerciseName;
  final MuscleGroup muscleGroup;
  final int restSeconds;
  final List<SetEntry> sets;

  const LoggedExercise({
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroup,
    this.restSeconds = 90,
    required this.sets,
  });

  double get totalVolume => sets
      .where((s) => s.completed)
      .fold<double>(0, (sum, s) => sum + s.volume);

  int get completedSetsCount => sets.where((s) => s.completed).length;

  LoggedExercise copyWith({
    String? exerciseId,
    String? exerciseName,
    MuscleGroup? muscleGroup,
    int? restSeconds,
    List<SetEntry>? sets,
  }) {
    return LoggedExercise(
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      restSeconds: restSeconds ?? this.restSeconds,
      sets: sets ?? this.sets,
    );
  }

  Map<String, dynamic> toJson() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'muscleGroup': muscleGroup.name,
        'restSeconds': restSeconds,
        'sets': sets.map((s) => s.toJson()).toList(),
      };

  factory LoggedExercise.fromJson(Map<String, dynamic> json) => LoggedExercise(
        exerciseId: json['exerciseId'] as String,
        exerciseName: json['exerciseName'] as String,
        muscleGroup: MuscleGroup.fromName(json['muscleGroup'] as String?),
        restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 90,
        sets: ((json['sets'] as List?) ?? const [])
            .map((e) => SetEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WorkoutSession {
  final String id;
  final String? routineId;
  final String routineName;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int durationSeconds;
  final List<LoggedExercise> exercises;
  final String notes;
  final bool syncedToSheets;

  const WorkoutSession({
    required this.id,
    this.routineId,
    required this.routineName,
    required this.startedAt,
    this.finishedAt,
    this.durationSeconds = 0,
    required this.exercises,
    this.notes = '',
    this.syncedToSheets = false,
  });

  double get totalVolume =>
      exercises.fold<double>(0, (sum, ex) => sum + ex.totalVolume);

  int get completedSetsCount =>
      exercises.fold<int>(0, (sum, ex) => sum + ex.completedSetsCount);

  WorkoutSession copyWith({
    String? id,
    String? routineId,
    String? routineName,
    DateTime? startedAt,
    DateTime? finishedAt,
    int? durationSeconds,
    List<LoggedExercise>? exercises,
    String? notes,
    bool? syncedToSheets,
  }) {
    return WorkoutSession(
      id: id ?? this.id,
      routineId: routineId ?? this.routineId,
      routineName: routineName ?? this.routineName,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      exercises: exercises ?? this.exercises,
      notes: notes ?? this.notes,
      syncedToSheets: syncedToSheets ?? this.syncedToSheets,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'routineId': routineId,
        'routineName': routineName,
        'startedAt': startedAt.toIso8601String(),
        'finishedAt': finishedAt?.toIso8601String(),
        'durationSeconds': durationSeconds,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'notes': notes,
        'syncedToSheets': syncedToSheets,
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) => WorkoutSession(
        id: json['id'] as String,
        routineId: json['routineId'] as String?,
        routineName: (json['routineName'] as String?) ?? 'Entreno Libre',
        startedAt: DateTime.tryParse((json['startedAt'] as String?) ?? '') ??
            DateTime.now(),
        finishedAt: json['finishedAt'] != null
            ? DateTime.tryParse(json['finishedAt'] as String)
            : null,
        durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
        exercises: ((json['exercises'] as List?) ?? const [])
            .map((e) => LoggedExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
        notes: (json['notes'] as String?) ?? '',
        syncedToSheets: (json['syncedToSheets'] as bool?) ?? false,
      );
}

class BodyMetric {
  final String id;
  final DateTime date;
  final double weight;
  final double? bodyFatPercent;
  final double? waistCm;
  final double? chestCm;
  final double? armCm;
  final double? thighCm;
  final String notes;
  final bool syncedToSheets;

  const BodyMetric({
    required this.id,
    required this.date,
    required this.weight,
    this.bodyFatPercent,
    this.waistCm,
    this.chestCm,
    this.armCm,
    this.thighCm,
    this.notes = '',
    this.syncedToSheets = false,
  });

  BodyMetric copyWith({
    String? id,
    DateTime? date,
    double? weight,
    double? bodyFatPercent,
    double? waistCm,
    double? chestCm,
    double? armCm,
    double? thighCm,
    String? notes,
    bool? syncedToSheets,
  }) {
    return BodyMetric(
      id: id ?? this.id,
      date: date ?? this.date,
      weight: weight ?? this.weight,
      bodyFatPercent: bodyFatPercent ?? this.bodyFatPercent,
      waistCm: waistCm ?? this.waistCm,
      chestCm: chestCm ?? this.chestCm,
      armCm: armCm ?? this.armCm,
      thighCm: thighCm ?? this.thighCm,
      notes: notes ?? this.notes,
      syncedToSheets: syncedToSheets ?? this.syncedToSheets,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'weight': weight,
        'bodyFatPercent': bodyFatPercent,
        'waistCm': waistCm,
        'chestCm': chestCm,
        'armCm': armCm,
        'thighCm': thighCm,
        'notes': notes,
        'syncedToSheets': syncedToSheets,
      };

  factory BodyMetric.fromJson(Map<String, dynamic> json) => BodyMetric(
        id: json['id'] as String,
        date: DateTime.tryParse((json['date'] as String?) ?? '') ??
            DateTime.now(),
        weight: (json['weight'] as num?)?.toDouble() ?? 0,
        bodyFatPercent: (json['bodyFatPercent'] as num?)?.toDouble(),
        waistCm: (json['waistCm'] as num?)?.toDouble(),
        chestCm: (json['chestCm'] as num?)?.toDouble(),
        armCm: (json['armCm'] as num?)?.toDouble(),
        thighCm: (json['thighCm'] as num?)?.toDouble(),
        notes: (json['notes'] as String?) ?? '',
        syncedToSheets: (json['syncedToSheets'] as bool?) ?? false,
      );
}

class GoogleSyncConfig {
  final String clientId;
  final String folderName;
  final String spreadsheetName;
  final String? folderId;
  final String? spreadsheetId;
  final String? spreadsheetUrl;
  final String? userEmail;
  final bool autoSync;
  final DateTime? lastSyncAt;

  const GoogleSyncConfig({
    this.clientId = '',
    this.folderName = 'GymFlow - Rutinas',
    this.spreadsheetName = 'GymFlow_Registros',
    this.folderId,
    this.spreadsheetId,
    this.spreadsheetUrl,
    this.userEmail,
    this.autoSync = true,
    this.lastSyncAt,
  });

  GoogleSyncConfig copyWith({
    String? clientId,
    String? folderName,
    String? spreadsheetName,
    String? folderId,
    String? spreadsheetId,
    String? spreadsheetUrl,
    String? userEmail,
    bool? autoSync,
    DateTime? lastSyncAt,
    bool clearSpreadsheet = false,
  }) {
    return GoogleSyncConfig(
      clientId: clientId ?? this.clientId,
      folderName: folderName ?? this.folderName,
      spreadsheetName: spreadsheetName ?? this.spreadsheetName,
      folderId: clearSpreadsheet ? null : (folderId ?? this.folderId),
      spreadsheetId:
          clearSpreadsheet ? null : (spreadsheetId ?? this.spreadsheetId),
      spreadsheetUrl:
          clearSpreadsheet ? null : (spreadsheetUrl ?? this.spreadsheetUrl),
      userEmail: userEmail ?? this.userEmail,
      autoSync: autoSync ?? this.autoSync,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'clientId': clientId,
        'folderName': folderName,
        'spreadsheetName': spreadsheetName,
        'folderId': folderId,
        'spreadsheetId': spreadsheetId,
        'spreadsheetUrl': spreadsheetUrl,
        'userEmail': userEmail,
        'autoSync': autoSync,
        'lastSyncAt': lastSyncAt?.toIso8601String(),
      };

  factory GoogleSyncConfig.fromJson(Map<String, dynamic> json) =>
      GoogleSyncConfig(
        clientId: (json['clientId'] as String?) ?? '',
        folderName: (json['folderName'] as String?) ?? 'GymFlow - Rutinas',
        spreadsheetName:
            (json['spreadsheetName'] as String?) ?? 'GymFlow_Registros',
        folderId: json['folderId'] as String?,
        spreadsheetId: json['spreadsheetId'] as String?,
        spreadsheetUrl: json['spreadsheetUrl'] as String?,
        userEmail: json['userEmail'] as String?,
        autoSync: (json['autoSync'] as bool?) ?? true,
        lastSyncAt: json['lastSyncAt'] != null
            ? DateTime.tryParse(json['lastSyncAt'] as String)
            : null,
      );
}

class AppSettings {
  final String weightUnit; // 'kg' or 'lb'
  final int defaultRestSeconds;
  final bool autoStartRestTimer;
  final bool soundEnabled;

  const AppSettings({
    this.weightUnit = 'kg',
    this.defaultRestSeconds = 90,
    this.autoStartRestTimer = true,
    this.soundEnabled = true,
  });

  double get quickStep => weightUnit == 'kg' ? 2.5 : 5.0;

  AppSettings copyWith({
    String? weightUnit,
    int? defaultRestSeconds,
    bool? autoStartRestTimer,
    bool? soundEnabled,
  }) {
    return AppSettings(
      weightUnit: weightUnit ?? this.weightUnit,
      defaultRestSeconds: defaultRestSeconds ?? this.defaultRestSeconds,
      autoStartRestTimer: autoStartRestTimer ?? this.autoStartRestTimer,
      soundEnabled: soundEnabled ?? this.soundEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'weightUnit': weightUnit,
        'defaultRestSeconds': defaultRestSeconds,
        'autoStartRestTimer': autoStartRestTimer,
        'soundEnabled': soundEnabled,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        weightUnit: (json['weightUnit'] as String?) ?? 'kg',
        defaultRestSeconds: (json['defaultRestSeconds'] as num?)?.toInt() ?? 90,
        autoStartRestTimer: (json['autoStartRestTimer'] as bool?) ?? true,
        soundEnabled: (json['soundEnabled'] as bool?) ?? true,
      );
}

class ExercisePR {
  final String exerciseId;
  final String exerciseName;
  final MuscleGroup muscleGroup;
  final double maxWeight;
  final int repsAtMaxWeight;
  final double estimated1RM;
  final DateTime date;

  const ExercisePR({
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroup,
    required this.maxWeight,
    required this.repsAtMaxWeight,
    required this.estimated1RM,
    required this.date,
  });
}

class ExerciseProgressPoint {
  final DateTime date;
  final double maxWeight;
  final double estimated1RM;
  final double totalVolume;
  final int bestReps;

  const ExerciseProgressPoint({
    required this.date,
    required this.maxWeight,
    required this.estimated1RM,
    required this.totalVolume,
    required this.bestReps,
  });
}
