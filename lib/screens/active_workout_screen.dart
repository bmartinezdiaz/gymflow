import 'package:flutter/material.dart';

import '../models/gym_models.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/exercise_picker_sheet.dart';
import '../widgets/exercise_visual.dart';
import '../widgets/rest_timer_banner.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  final GymStore store;
  const ActiveWorkoutScreen({super.key, required this.store});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _notesCtrl.text = widget.store.activeWorkout?.notes ?? '';
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    final ex = await showExercisePickerSheet(context, widget.store);
    if (ex == null) return;
    await widget.store.addExerciseToActiveWorkout(ex);
  }

  Future<void> _editTitle() async {
    final workout = widget.store.activeWorkout;
    if (workout == null) return;
    final ctrl = TextEditingController(text: workout.routineName);
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Nombre del entreno'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Ej. Empuje pesado'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (next != null && next.isNotEmpty) {
      await widget.store.updateActiveWorkoutMeta(routineName: next);
    }
  }

  Future<void> _confirmCancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('¿Descartar entrenamiento?'),
        content: const Text(
          'Se perderán las series registradas en esta sesión actual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Seguir entrenando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.coral),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.store.cancelActiveWorkout();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _finishWorkout() async {
    final workout = widget.store.activeWorkout;
    if (workout == null) return;

    if (workout.completedSetsCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Marca al menos una serie con ✓ antes de finalizar.'),
        ),
      );
      return;
    }

    await widget.store.updateActiveWorkoutMeta(notes: _notesCtrl.text.trim());
    final result = await widget.store.finishActiveWorkout();
    if (result == null || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '¡Entrenamiento guardado!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              result.session.routineName,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _SummaryStat(
                  label: 'Duración',
                  value: Formatters.durationLabel(result.session.durationSeconds),
                ),
                _SummaryStat(
                  label: 'Series',
                  value: '${result.session.completedSetsCount}',
                ),
                _SummaryStat(
                  label: 'Volumen',
                  value: Formatters.volume(
                    result.session.totalVolume,
                    widget.store.settings.weightUnit,
                  ),
                ),
              ],
            ),
            if (result.newPRExerciseNames.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.amber.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.workspace_premium_rounded,
                            color: AppColors.amber, size: 18),
                        SizedBox(width: 6),
                        Text(
                          '¡Nuevos Récords Personales!',
                          style: TextStyle(
                            color: AppColors.amber,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...result.newPRExerciseNames.map(
                      (name) => Text(
                        '• $name',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('¡Listo!'),
            ),
          ),
        ],
      ),
    );

    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickRestSeconds(int exerciseIndex, int current) async {
    const options = [45, 60, 75, 90, 120, 150, 180];
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Temporizador de descanso',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: options.map((sec) {
                final selected = sec == current;
                return ChoiceChip(
                  label: Text('${sec}s'),
                  selected: selected,
                  onSelected: (_) => Navigator.pop(ctx, sec),
                  selectedColor: AppColors.secondarySoft,
                  labelStyle: monoStyle.copyWith(
                    color: selected ? AppColors.secondary : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  side: BorderSide(
                    color: selected ? AppColors.secondary : AppColors.border,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                widget.store.startRestTimer(current);
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text('Iniciar descanso ahora (${current}s)'),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await widget.store.updateActiveWorkoutRest(exerciseIndex, chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final workout = widget.store.activeWorkout;
        if (workout == null) {
          return const Scaffold(
            body: Center(child: Text('No hay entrenamiento activo.')),
          );
        }

        final unit = widget.store.settings.weightUnit;
        final step = widget.store.settings.quickStep;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
              tooltip: 'Minimizar entrenamiento',
              onPressed: () => Navigator.pop(context),
            ),
            title: GestureDetector(
              onTap: _editTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          workout.routineName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit_rounded,
                          size: 14, color: AppColors.textMuted),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.fiber_manual_record_rounded,
                          size: 9, color: AppColors.primary),
                      const SizedBox(width: 5),
                      Text(
                        '${Formatters.timerMMSS(widget.store.activeElapsedSeconds)} · ${workout.completedSetsCount} series · ${Formatters.volume(workout.totalVolume, unit)}',
                        style: monoStyle.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                onPressed: _confirmCancel,
                tooltip: 'Descartar',
                icon: const Icon(Icons.close_rounded, color: AppColors.coral),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: FilledButton(
                  onPressed: _finishWorkout,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: const Color(0xFF04120A),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text(
                    'Terminar',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
                  children: [
                    if (workout.exercises.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.bolt_rounded,
                                  color: AppColors.primary, size: 30),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Entreno libre listo',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Agrega tu primer ejercicio para empezar a registrar series y pesos.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ...List.generate(workout.exercises.length, (exIdx) {
                      final ex = workout.exercises[exIdx];
                      final lastPerf =
                          widget.store.getLastPerformanceForExercise(ex.exerciseId);
                      return _ActiveExerciseCard(
                        exerciseIndex: exIdx,
                        exercise: ex,
                        lastPerformance: lastPerf,
                        unit: unit,
                        quickStep: step,
                        store: widget.store,
                        onPickRest: () =>
                            _pickRestSeconds(exIdx, ex.restSeconds),
                      );
                    }),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _addExercise,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          side: const BorderSide(
                              color: AppColors.primary, width: 1.2),
                          foregroundColor: AppColors.primary,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text(
                          'Agregar ejercicio',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notas de la sesión (opcional)',
                        hintText: 'Ej. Buena energía, subir 2.5 kg en banca próxima vez...',
                      ),
                    ),
                  ],
                ),
              ),
              RestTimerBanner(store: widget.store),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveExerciseCard extends StatelessWidget {
  final int exerciseIndex;
  final LoggedExercise exercise;
  final LoggedExercise? lastPerformance;
  final String unit;
  final double quickStep;
  final GymStore store;
  final VoidCallback onPickRest;

  const _ActiveExerciseCard({
    required this.exerciseIndex,
    required this.exercise,
    required this.lastPerformance,
    required this.unit,
    required this.quickStep,
    required this.store,
    required this.onPickRest,
  });

  @override
  Widget build(BuildContext context) {
    final prevCompleted =
        lastPerformance?.sets.where((s) => s.completed).toList() ?? const <SetEntry>[];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
            child: Row(
              children: [
                Builder(builder: (ctx) {
                  final fullEx = store.findExerciseById(exercise.exerciseId) ??
                      Exercise(
                        id: exercise.exerciseId,
                        name: exercise.exerciseName,
                        muscleGroup: exercise.muscleGroup,
                      );
                  return ExerciseThumbnail.fromExercise(
                    fullEx,
                    width: 56,
                    height: 56,
                    borderRadius: 14,
                    showZoomIcon: true,
                    onTap: () => showExerciseGuideSheet(ctx, store, fullEx),
                  );
                }),
                const SizedBox(width: 11),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      final fullEx =
                          store.findExerciseById(exercise.exerciseId) ??
                              Exercise(
                                id: exercise.exerciseId,
                                name: exercise.exerciseName,
                                muscleGroup: exercise.muscleGroup,
                              );
                      showExerciseGuideSheet(context, store, fullEx);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exercise.exerciseName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              exercise.muscleGroup.label,
                              style: TextStyle(
                                color: exercise.muscleGroup.color,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              '· Ver guía',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: onPickRest,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.secondarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined,
                            size: 14, color: AppColors.secondary),
                        const SizedBox(width: 4),
                        Text(
                          '${exercise.restSeconds}s',
                          style: monoStyle.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  color: AppColors.surfaceAlt,
                  icon: const Icon(Icons.more_vert_rounded,
                      size: 19, color: AppColors.textSecondary),
                  onSelected: (v) {
                    if (v == 'rest') {
                      store.startRestTimer(exercise.restSeconds);
                    } else if (v == 'remove') {
                      store.removeExerciseFromActiveWorkout(exerciseIndex);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'rest',
                      child: Text('Iniciar descanso ahora'),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Quitar ejercicio',
                          style: TextStyle(color: AppColors.coral)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (prevCompleted.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.history_rounded,
                        size: 14, color: AppColors.amber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Última vez: ${prevCompleted.map((s) => '${Formatters.weight(s.weight)}$unit×${s.reps}').join('  ·  ')}',
                        style: monoStyle.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                const SizedBox(
                  width: 30,
                  child: Text(
                    'SET',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(
                  width: 68,
                  child: Text(
                    'ANTERIOR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'PESO (${unit.toUpperCase()})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'REPS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 50),
              ],
            ),
          ),
          ...List.generate(exercise.sets.length, (setIdx) {
            final set = exercise.sets[setIdx];
            final prev = setIdx < prevCompleted.length
                ? prevCompleted[setIdx]
                : (prevCompleted.isNotEmpty ? prevCompleted.last : null);
            return _SetRow(
              key: ValueKey('${exercise.exerciseId}_${exerciseIndex}_$setIdx'),
              set: set,
              previousSet: prev,
              unit: unit,
              quickStep: quickStep,
              canDelete: exercise.sets.length > 1,
              onChanged: ({double? weight, int? reps, bool? completed}) {
                store.updateActiveSet(
                  exerciseIndex,
                  setIdx,
                  weight: weight,
                  reps: reps,
                  completed: completed,
                );
              },
              onDelete: () =>
                  store.removeSetFromActiveExercise(exerciseIndex, setIdx),
            );
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => store.addSetToActiveExercise(exerciseIndex),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.surfaceAlt,
                  foregroundColor: AppColors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Agregar serie',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatefulWidget {
  final SetEntry set;
  final SetEntry? previousSet;
  final String unit;
  final double quickStep;
  final bool canDelete;
  final void Function({double? weight, int? reps, bool? completed}) onChanged;
  final VoidCallback onDelete;

  const _SetRow({
    super.key,
    required this.set,
    required this.previousSet,
    required this.unit,
    required this.quickStep,
    required this.canDelete,
    required this.onChanged,
    required this.onDelete,
  });

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late TextEditingController _weightCtrl;
  late TextEditingController _repsCtrl;
  final _weightFocus = FocusNode();
  final _repsFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
      text: widget.set.weight > 0 ? Formatters.weight(widget.set.weight) : '',
    );
    _repsCtrl = TextEditingController(
      text: widget.set.reps > 0 ? '${widget.set.reps}' : '',
    );
  }

  @override
  void didUpdateWidget(covariant _SetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_weightFocus.hasFocus && oldWidget.set.weight != widget.set.weight) {
      _weightCtrl.text =
          widget.set.weight > 0 ? Formatters.weight(widget.set.weight) : '';
    }
    if (!_repsFocus.hasFocus && oldWidget.set.reps != widget.set.reps) {
      _repsCtrl.text = widget.set.reps > 0 ? '${widget.set.reps}' : '';
    }
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _repsCtrl.dispose();
    _weightFocus.dispose();
    _repsFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completed = widget.set.completed;
    final prevText = widget.previousSet == null
        ? '—'
        : '${Formatters.weight(widget.previousSet!.weight)}×${widget.previousSet!.reps}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      decoration: BoxDecoration(
        color: completed ? AppColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          GestureDetector(
            onLongPress: widget.canDelete ? widget.onDelete : null,
            child: Container(
              width: 28,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: completed
                    ? AppColors.primary.withOpacity(0.24)
                    : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${widget.set.setNumber}',
                style: monoStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: completed ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 68,
            child: GestureDetector(
              onTap: widget.previousSet == null
                  ? null
                  : () {
                      widget.onChanged(
                        weight: widget.previousSet!.weight,
                        reps: widget.previousSet!.reps,
                      );
                    },
              child: Text(
                prevText,
                textAlign: TextAlign.center,
                style: monoStyle.copyWith(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _weightCtrl,
                focusNode: _weightFocus,
                textAlign: TextAlign.center,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: monoStyle.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  fillColor:
                      completed ? AppColors.surface : AppColors.surfaceAlt,
                ),
                onChanged: (v) {
                  final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
                  widget.onChanged(weight: parsed);
                },
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _repsCtrl,
                focusNode: _repsFocus,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                style: monoStyle.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  fillColor:
                      completed ? AppColors.surface : AppColors.surfaceAlt,
                ),
                onChanged: (v) {
                  final parsed = int.tryParse(v) ?? 0;
                  widget.onChanged(reps: parsed);
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => widget.onChanged(completed: !completed),
            borderRadius: BorderRadius.circular(11),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 42,
              height: 40,
              decoration: BoxDecoration(
                color: completed ? AppColors.primary : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: completed ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 22,
                color: completed
                    ? const Color(0xFF04120A)
                    : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: monoStyle.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
