import '../models/gym_models.dart';

class DefaultData {
  static List<Exercise> exercises() => const [
        // Pecho
        Exercise(
          id: 'ex_bench_bar',
          name: 'Press Banca con Barra',
          muscleGroup: MuscleGroup.pecho,
          equipment: 'Barra',
          instructions:
              'Acostado en banco plano, pies firmes y escápulas retraídas. Baja la barra controlada al centro del pecho y empuja arriba sin despegar los glúteos.',
        ),
        Exercise(
          id: 'ex_incline_db',
          name: 'Press Inclinado con Mancuernas',
          muscleGroup: MuscleGroup.pecho,
          equipment: 'Mancuernas',
          instructions:
              'Banco a 30°. Baja las mancuernas con codos a 45° respecto al torso hasta estirar el pecho superior y empuja juntándolas suavemente arriba.',
        ),
        Exercise(
          id: 'ex_cable_fly',
          name: 'Aperturas en Polea',
          muscleGroup: MuscleGroup.pecho,
          equipment: 'Polea',
          instructions:
              'Da un paso adelante con el torso levemente inclinado. Mantén una ligera flexión en los codos y abraza al frente apretando el pecho 1 segundo.',
        ),
        Exercise(
          id: 'ex_chest_press',
          name: 'Press Pecho en Máquina',
          muscleGroup: MuscleGroup.pecho,
          equipment: 'Máquina',
          instructions:
              'Ajusta el asiento para que los agarres queden a la altura del pecho medio. Empuja al frente exhalando y regresa lento sin soltar la tensión.',
        ),
        Exercise(
          id: 'ex_dips',
          name: 'Fondos en Paralelas',
          muscleGroup: MuscleGroup.pecho,
          equipment: 'Peso corporal',
          instructions:
              'Inclina el torso ligeramente hacia adelante para enfocar el pecho. Baja controlado hasta que los brazos queden paralelos y empuja arriba.',
        ),

        // Espalda
        Exercise(
          id: 'ex_pullups',
          name: 'Dominadas',
          muscleGroup: MuscleGroup.espalda,
          equipment: 'Peso corporal',
          instructions:
              'Agarre prono algo más ancho que los hombros. Inicia deprimiendo escápulas y sube llevando el pecho hacia la barra; baja con control total.',
        ),
        Exercise(
          id: 'ex_lat_pulldown',
          name: 'Jalón al Pecho',
          muscleGroup: MuscleGroup.espalda,
          equipment: 'Polea',
          instructions:
              'Rodillas bien sujetas. Tira de la barra hacia la parte alta del pecho dirigiendo los codos hacia abajo y atrás, sin balancear la espalda.',
        ),
        Exercise(
          id: 'ex_barbell_row',
          name: 'Remo con Barra',
          muscleGroup: MuscleGroup.espalda,
          equipment: 'Barra',
          instructions:
              'Inclina el torso a ~45° manteniendo la espalda recta y el abdomen firme. Lleva la barra hacia la parte baja del abdomen apretando la espalda.',
        ),
        Exercise(
          id: 'ex_seated_row',
          name: 'Remo Sentado en Polea',
          muscleGroup: MuscleGroup.espalda,
          equipment: 'Polea',
          instructions:
              'Espalda erguida y pecho alto. Jala el agarre hacia el ombligo juntando escápulas atrás; extiende los brazos lento sin encorvar la zona lumbar.',
        ),
        Exercise(
          id: 'ex_db_row',
          name: 'Remo con Mancuerna a 1 Mano',
          muscleGroup: MuscleGroup.espalda,
          equipment: 'Mancuernas',
          instructions:
              'Apoya rodilla y mano libre en un banco plano. Tira de la mancuerna hacia la cadera rozando el costado para activar el dorsal.',
        ),
        Exercise(
          id: 'ex_deadlift',
          name: 'Peso Muerto Convencional',
          muscleGroup: MuscleGroup.espalda,
          equipment: 'Barra',
          instructions:
              'Barra pegada a las espinillas, pecho arriba y espalda neutra. Empuja el suelo con las piernas y extiende cadera hasta quedar erguido.',
        ),

        // Piernas
        Exercise(
          id: 'ex_squat',
          name: 'Sentadilla con Barra',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Barra',
          instructions:
              'Barra apoyada en trapecio, pies al ancho de hombros. Baja llevando cadera atrás y rodillas alineadas con las puntas; sube empujando con todo el pie.',
        ),
        Exercise(
          id: 'ex_leg_press',
          name: 'Prensa de Piernas',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Máquina',
          instructions:
              'Apoya completamente la espalda baja y glúteos en el respaldo. Baja el carro controlado hasta ~90° y empuja sin bloquear del todo las rodillas.',
        ),
        Exercise(
          id: 'ex_rdl',
          name: 'Peso Muerto Rumano (RDL)',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Barra',
          instructions:
              'Rodillas semiflexionadas fijas. Empuja la cadera hacia atrás deslizando la barra pegada a los muslos hasta sentir estiramiento femoral y sube.',
        ),
        Exercise(
          id: 'ex_leg_ext',
          name: 'Extensión de Cuádriceps',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Máquina',
          instructions:
              'Alinea el eje de la máquina con tus rodillas. Extiende las piernas sosteniendo 1 segundo arriba apretando el cuádriceps y baja lento.',
        ),
        Exercise(
          id: 'ex_leg_curl',
          name: 'Curl Femoral',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Máquina',
          instructions:
              'Mantén la cadera pegada al asiento. Flexiona las rodillas llevando los talones hacia los glúteos y regresa controlando la fase excéntrica.',
        ),
        Exercise(
          id: 'ex_bulgarian',
          name: 'Sentadilla Búlgara',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Mancuernas',
          instructions:
              'Empeine trasero apoyado en banco y paso largo adelante. Baja la rodilla trasera hacia el suelo manteniendo el torso firme y sube con la pierna delantera.',
        ),
        Exercise(
          id: 'ex_hip_thrust',
          name: 'Hip Thrust',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Barra',
          instructions:
              'Espalda alta apoyada en banco y barra acolchada sobre la cadera. Eleva la pelvis apretando fuerte los glúteos arriba con la barbilla recogida.',
        ),
        Exercise(
          id: 'ex_calf_raise',
          name: 'Elevación de Talones (Gemelos)',
          muscleGroup: MuscleGroup.piernas,
          equipment: 'Máquina',
          instructions:
              'Puntas de los pies en la plataforma. Baja los talones para estirar por completo el gemelo y sube al máximo haciendo una pausa de 1 segundo.',
        ),

        // Hombros
        Exercise(
          id: 'ex_ohp',
          name: 'Press Militar',
          muscleGroup: MuscleGroup.hombros,
          equipment: 'Barra',
          instructions:
              'De pie con abdomen y glúteos firmes. Empuja la barra desde las clavículas en línea vertical por encima de la cabeza sin arquear la espalda baja.',
        ),
        Exercise(
          id: 'ex_db_shoulder',
          name: 'Press Hombro con Mancuernas',
          muscleGroup: MuscleGroup.hombros,
          equipment: 'Mancuernas',
          instructions:
              'Sentado con respaldo casi vertical. Empuja las mancuernas desde la altura de las orejas hacia arriba manteniendo los codos ligeramente adelantados.',
        ),
        Exercise(
          id: 'ex_lat_raise',
          name: 'Elevaciones Laterales',
          muscleGroup: MuscleGroup.hombros,
          equipment: 'Mancuernas',
          instructions:
              'Codos semiflexionados. Eleva los brazos hacia los lados hasta la altura de los hombros (no más arriba) y desciende despacio controlando el peso.',
        ),
        Exercise(
          id: 'ex_face_pull',
          name: 'Face Pull en Polea',
          muscleGroup: MuscleGroup.hombros,
          equipment: 'Polea',
          instructions:
              'Polea a la altura del rostro con cuerda. Jala hacia tus orejas separando la cuerda y rotando externamente los hombros con codos altos.',
        ),
        Exercise(
          id: 'ex_rear_delt',
          name: 'Pájaros / Deltoide Posterior',
          muscleGroup: MuscleGroup.hombros,
          equipment: 'Máquina',
          instructions:
              'Pecho apoyado en el cojín. Abre los brazos hacia atrás pensando en empujar con los codos para aislar la parte posterior del hombro.',
        ),

        // Bíceps
        Exercise(
          id: 'ex_bicep_bar',
          name: 'Curl con Barra Z',
          muscleGroup: MuscleGroup.biceps,
          equipment: 'Barra',
          instructions:
              'Codos pegados a los costados. Sube la barra Z flexionando solo los antebrazos sin balancear el cuerpo y baja lentamente hasta casi extender.',
        ),
        Exercise(
          id: 'ex_hammer',
          name: 'Curl Martillo',
          muscleGroup: MuscleGroup.biceps,
          equipment: 'Mancuernas',
          instructions:
              'Agarre neutro (palmas enfrentadas). Eleva las mancuernas hacia los hombros trabajando bíceps y braquial sin mover los codos hacia adelante.',
        ),
        Exercise(
          id: 'ex_incline_curl',
          name: 'Curl Inclinado con Mancuernas',
          muscleGroup: MuscleGroup.biceps,
          equipment: 'Mancuernas',
          instructions:
              'En banco inclinado a 45°, deja colgar los brazos detrás del torso para máximo estiramiento del bíceps y sube con las palmas hacia arriba.',
        ),

        // Tríceps
        Exercise(
          id: 'ex_tricep_push',
          name: 'Extensión de Tríceps en Polea',
          muscleGroup: MuscleGroup.triceps,
          equipment: 'Polea',
          instructions:
              'Codos fijos pegados a las costillas. Empuja la cuerda o barra hacia abajo extendiendo completamente el codo y separando las puntas al final.',
        ),
        Exercise(
          id: 'ex_skullcrusher',
          name: 'Press Francés',
          muscleGroup: MuscleGroup.triceps,
          equipment: 'Barra',
          instructions:
              'Acostado en banco plano, brazos casi verticales. Flexiona los codos bajando la barra detrás de la frente y extiende arriba apretando el tríceps.',
        ),
        Exercise(
          id: 'ex_overhead_tri',
          name: 'Extensión Tras Nuca en Polea',
          muscleGroup: MuscleGroup.triceps,
          equipment: 'Polea',
          instructions:
              'De espaldas a la polea, inclina levemente el torso con los codos apuntando arriba. Extiende los brazos hacia el frente estirando la cabeza larga.',
        ),

        // Core
        Exercise(
          id: 'ex_plank',
          name: 'Plancha Abdominal (seg)',
          muscleGroup: MuscleGroup.core,
          equipment: 'Peso corporal',
          instructions:
              'Antebrazos bajo los hombros, cuerpo en línea recta desde la cabeza a los talones. Aprieta abdomen y glúteos evitando que caiga la cadera.',
        ),
        Exercise(
          id: 'ex_cable_crunch',
          name: 'Crunch en Polea',
          muscleGroup: MuscleGroup.core,
          equipment: 'Polea',
          instructions:
              'De rodillas sosteniendo la cuerda a los lados de la cabeza. Enrolla la columna llevando las costillas hacia la pelvis sin mover la cadera.',
        ),
        Exercise(
          id: 'ex_leg_raise',
          name: 'Elevación de Piernas Colgado',
          muscleGroup: MuscleGroup.core,
          equipment: 'Peso corporal',
          instructions:
              'Colgado de la barra con hombros activos. Eleva piernas o rodillas hacia el pecho rotando la pelvis hacia arriba y baja sin balancearte.',
        ),

        // Cardio
        Exercise(
          id: 'ex_treadmill',
          name: 'Caminadora Inclinada (min)',
          muscleGroup: MuscleGroup.cardio,
          equipment: 'Cardio',
          instructions:
              'Ajusta inclinación entre 8% y 12% a paso firme (4.5–5.5 km/h). Camina erguido sin sostenerte fuerte de las barras para mayor quema calórica.',
        ),
      ];

  static String instructionsFor(String exerciseId) {
    for (final ex in exercises()) {
      if (ex.id == exerciseId) return ex.instructions;
    }
    return '';
  }

  static List<RoutineTemplate> starterRoutines() {
    final now = DateTime.now();
    return [
      RoutineTemplate(
        id: 'rt_push',
        name: 'Empuje (Push)',
        subtitle: 'Pecho · Hombro · Tríceps',
        accentValue: 0xFF38BDF8,
        createdAt: now,
        exercises: const [
          RoutineExercise(exerciseId: 'ex_bench_bar', targetSets: 4, targetReps: '6-8', restSeconds: 120),
          RoutineExercise(exerciseId: 'ex_incline_db', targetSets: 3, targetReps: '8-12', restSeconds: 90),
          RoutineExercise(exerciseId: 'ex_db_shoulder', targetSets: 3, targetReps: '8-10', restSeconds: 90),
          RoutineExercise(exerciseId: 'ex_lat_raise', targetSets: 4, targetReps: '12-15', restSeconds: 60),
          RoutineExercise(exerciseId: 'ex_tricep_push', targetSets: 3, targetReps: '10-12', restSeconds: 60),
        ],
      ),
      RoutineTemplate(
        id: 'rt_pull',
        name: 'Tirón (Pull)',
        subtitle: 'Espalda · Deltoide Post. · Bíceps',
        accentValue: 0xFF22C55E,
        createdAt: now,
        exercises: const [
          RoutineExercise(exerciseId: 'ex_lat_pulldown', targetSets: 4, targetReps: '8-10', restSeconds: 90),
          RoutineExercise(exerciseId: 'ex_barbell_row', targetSets: 4, targetReps: '6-10', restSeconds: 120),
          RoutineExercise(exerciseId: 'ex_seated_row', targetSets: 3, targetReps: '10-12', restSeconds: 90),
          RoutineExercise(exerciseId: 'ex_face_pull', targetSets: 3, targetReps: '12-15', restSeconds: 60),
          RoutineExercise(exerciseId: 'ex_bicep_bar', targetSets: 3, targetReps: '10-12', restSeconds: 60),
          RoutineExercise(exerciseId: 'ex_hammer', targetSets: 3, targetReps: '10-12', restSeconds: 60),
        ],
      ),
      RoutineTemplate(
        id: 'rt_legs',
        name: 'Pierna (Legs)',
        subtitle: 'Cuádriceps · Femoral · Glúteo · Gemelo',
        accentValue: 0xFFF59E0B,
        createdAt: now,
        exercises: const [
          RoutineExercise(exerciseId: 'ex_squat', targetSets: 4, targetReps: '6-8', restSeconds: 150),
          RoutineExercise(exerciseId: 'ex_rdl', targetSets: 3, targetReps: '8-10', restSeconds: 120),
          RoutineExercise(exerciseId: 'ex_leg_press', targetSets: 3, targetReps: '10-12', restSeconds: 90),
          RoutineExercise(exerciseId: 'ex_leg_curl', targetSets: 3, targetReps: '10-12', restSeconds: 75),
          RoutineExercise(exerciseId: 'ex_calf_raise', targetSets: 4, targetReps: '12-15', restSeconds: 60),
        ],
      ),
    ];
  }
}
