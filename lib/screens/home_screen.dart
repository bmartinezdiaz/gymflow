import 'package:flutter/material.dart';

import '../models/gym_models.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/exercise_visual.dart';
import 'active_workout_screen.dart';
import 'routine_editor_screen.dart';

class HomeScreen extends StatelessWidget {
  final GymStore store;
  final VoidCallback onOpenSyncTab;

  const HomeScreen({
    super.key,
    required this.store,
    required this.onOpenSyncTab,
  });

  Future<void> _openActiveWorkout(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveWorkoutScreen(store: store),
      ),
    );
  }

  Future<void> _startRoutine(BuildContext context, RoutineTemplate routine) async {
    if (store.activeWorkout != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Entrenamiento en curso'),
          content: Text(
            'Ya tienes activo "${store.activeWorkout!.routineName}". ¿Quieres retomarlo o iniciar "${routine.name}" desde cero?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Retomar actual'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Iniciar nueva'),
            ),
          ],
        ),
      );
      if (replace == null) return;
      if (replace == false && context.mounted) {
        await _openActiveWorkout(context);
        return;
      }
    }

    await store.startWorkoutFromRoutine(routine);
    if (context.mounted) {
      await _openActiveWorkout(context);
    }
  }

  Future<void> _startFree(BuildContext context) async {
    if (store.activeWorkout != null) {
      await _openActiveWorkout(context);
      return;
    }
    await store.startFreeWorkout();
    if (context.mounted) {
      await _openActiveWorkout(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = store.activeWorkout;
    final pending = store.pendingSyncCount;
    final hasSheet = store.syncConfig.spreadsheetId != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Top Brand + Sync Status Pill
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                store.currentUser?.initials ?? 'GF',
                style: const TextStyle(
                  color: Color(0xFF04120A),
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.currentUser != null
                        ? 'Hola, ${store.currentUser!.name}'
                        : 'GymFlow',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const Text(
                    'GymFlow · Toca un ejercicio para ver su guía',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: onOpenSyncTab,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: hasSheet
                      ? (pending > 0 ? AppColors.amberSoft : AppColors.primarySoft)
                      : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: hasSheet
                        ? (pending > 0 ? AppColors.amber : AppColors.primary)
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasSheet
                          ? (pending > 0
                              ? Icons.cloud_upload_outlined
                              : Icons.cloud_done_rounded)
                          : Icons.table_chart_outlined,
                      size: 15,
                      color: hasSheet
                          ? (pending > 0 ? AppColors.amber : AppColors.primary)
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      hasSheet
                          ? (pending > 0 ? '$pending pend.' : 'Sheets OK')
                          : 'Google Sheets',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: hasSheet
                            ? (pending > 0 ? AppColors.amber : AppColors.primary)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Resume active workout banner
        if (active != null) ...[
          InkWell(
            onTap: () => _openActiveWorkout(context),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.22),
                    AppColors.secondary.withOpacity(0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary, width: 1.4),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFF04120A),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ENTRENAMIENTO EN CURSO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          active.routineName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${Formatters.timerMMSS(store.activeElapsedSeconds)} · ${active.completedSetsCount} series listas',
                          style: monoStyle.copyWith(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Weekly Overview KPIs
        Row(
          children: [
            _MiniKpi(
              label: 'Esta semana',
              value: '${store.workoutsThisWeek}',
              icon: Icons.calendar_today_rounded,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            _MiniKpi(
              label: 'Racha (sem)',
              value: '${store.currentStreakWeeks}',
              icon: Icons.local_fire_department_rounded,
              color: AppColors.amber,
            ),
            const SizedBox(width: 10),
            _MiniKpi(
              label: 'Sesiones',
              value: '${store.sessions.length}',
              icon: Icons.fitness_center_rounded,
              color: AppColors.secondary,
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Quick Start Free Workout CTA
        InkWell(
          onTap: () => _startFree(context),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Iniciar entreno libre',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Elige ejercicios sobre la marcha sin plantilla',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Color(0xFF04120A),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 22),

        // Routines Section Header
        Row(
          children: [
            const Text(
              'Mis Rutinas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RoutineEditorScreen(store: store),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nueva rutina'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (store.routines.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'Aún no tienes plantillas de rutina',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RoutineEditorScreen(store: store),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Crear mi primera rutina'),
                  ),
                ],
              ),
            ),
          )
        else
          ...store.routines.map((routine) {
            final resolvedExercises = routine.exercises
                .map((re) => store.findExerciseById(re.exerciseId))
                .whereType<Exercise>()
                .toList();

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 5,
                          height: 36,
                          decoration: BoxDecoration(
                            color: routine.accentColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                routine.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (routine.subtitle.isNotEmpty)
                                Text(
                                  routine.subtitle,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          color: AppColors.surfaceAlt,
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            color: AppColors.textSecondary,
                          ),
                          onSelected: (action) {
                            if (action == 'edit') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RoutineEditorScreen(
                                    store: store,
                                    existing: routine,
                                  ),
                                ),
                              );
                            } else if (action == 'duplicate') {
                              store.duplicateRoutine(routine);
                            } else if (action == 'delete') {
                              store.deleteRoutine(routine.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Editar')),
                            PopupMenuItem(
                                value: 'duplicate', child: Text('Duplicar')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Eliminar',
                                  style: TextStyle(color: AppColors.coral)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (resolvedExercises.isNotEmpty)
                      SizedBox(
                        height: 86,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: resolvedExercises.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (ctx, idx) {
                            final ex = resolvedExercises[idx];
                            return GestureDetector(
                              onTap: () => showExerciseGuideSheet(
                                context,
                                store,
                                ex,
                              ),
                              child: SizedBox(
                                width: 68,
                                child: Column(
                                  children: [
                                    ExerciseThumbnail.fromExercise(
                                      ex,
                                      width: 58,
                                      height: 58,
                                      borderRadius: 13,
                                      showZoomIcon: true,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      ex.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${routine.exercises.length} ejercicios',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: () => _startRoutine(context, routine),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: routine.accentColor,
                            foregroundColor: const Color(0xFF04120A),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Entrenar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),

        if (store.sessions.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Sesiones Recientes',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...store.sessions.take(3).map(
                (s) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.routineName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${Formatters.fullDate(s.startedAt)} · ${Formatters.durationLabel(s.durationSeconds)} · ${s.completedSetsCount} series',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Formatters.volume(
                                s.totalVolume, store.settings.weightUnit),
                            style: monoStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Icon(
                            s.syncedToSheets
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_queue_rounded,
                            size: 14,
                            color: s.syncedToSheets
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _MiniKpi extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniKpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: monoStyle.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
