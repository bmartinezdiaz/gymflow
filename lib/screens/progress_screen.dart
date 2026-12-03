import 'package:flutter/material.dart';

import '../models/gym_models.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/trend_line_chart.dart';

class ProgressScreen extends StatefulWidget {
  final GymStore store;
  const ProgressScreen({super.key, required this.store});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _tabIndex = 0; // 0: Gráficas, 1: PRs, 2: Historial
  String? _selectedExerciseId;
  int _chartMode = 0; // 0: Peso Máx, 1: 1RM Est., 2: Volumen

  @override
  Widget build(BuildContext context) {
    final unit = widget.store.settings.weightUnit;
    final prs = widget.store.getPersonalRecords();
    final sessions = widget.store.sessions;

    // Build list of exercises that have logged data
    final loggedExerciseIds = <String>{};
    final loggedExercises = <({String id, String name, MuscleGroup group})>[];
    for (final s in sessions) {
      for (final ex in s.exercises) {
        if (ex.completedSetsCount > 0 && loggedExerciseIds.add(ex.exerciseId)) {
          loggedExercises.add(
            (id: ex.exerciseId, name: ex.exerciseName, group: ex.muscleGroup),
          );
        }
      }
    }

    if (_selectedExerciseId == null && loggedExercises.isNotEmpty) {
      _selectedExerciseId = loggedExercises.first.id;
    } else if (_selectedExerciseId != null &&
        !loggedExerciseIds.contains(_selectedExerciseId) &&
        loggedExercises.isNotEmpty) {
      _selectedExerciseId = loggedExercises.first.id;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Progreso & PRs',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events_rounded,
                        size: 15, color: AppColors.amber),
                    const SizedBox(width: 4),
                    Text(
                      '${prs.length} PRs',
                      style: monoStyle.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                _SegmentBtn(
                  label: 'Gráficas',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                _SegmentBtn(
                  label: 'Récords (PR)',
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                _SegmentBtn(
                  label: 'Historial (${sessions.length})',
                  selected: _tabIndex == 2,
                  onTap: () => setState(() => _tabIndex = 2),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _tabIndex == 0
              ? _buildChartsTab(loggedExercises, unit)
              : _tabIndex == 1
                  ? _buildPrsTab(prs, unit)
                  : _buildHistoryTab(sessions, unit),
        ),
      ],
    );
  }

  Widget _buildChartsTab(
    List<({String id, String name, MuscleGroup group})> loggedExercises,
    String unit,
  ) {
    if (loggedExercises.isEmpty) {
      return const _EmptyProgressState(
        icon: Icons.show_chart_rounded,
        title: 'Tus gráficas aparecerán aquí',
        subtitle:
            'Completa tu primer entrenamiento para ver la evolución de tus pesos, 1RM estimado y volumen por ejercicio.',
      );
    }

    final history = _selectedExerciseId == null
        ? const <ExerciseProgressPoint>[]
        : widget.store.getExerciseHistory(_selectedExerciseId!);

    final chartPoints = history.map((p) {
      final val = _chartMode == 0
          ? p.maxWeight
          : (_chartMode == 1 ? p.estimated1RM : p.totalVolume);
      return ChartPoint(date: p.date, value: val);
    }).toList();

    final accent = _chartMode == 0
        ? AppColors.primary
        : (_chartMode == 1 ? AppColors.amber : AppColors.secondary);
    final suffix = _chartMode == 2 ? '$unit vol' : unit;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      children: [
        DropdownButtonFormField<String>(
          value: _selectedExerciseId,
          dropdownColor: AppColors.surfaceAlt,
          decoration: const InputDecoration(
            labelText: 'Ejercicio a analizar',
            prefixIcon: Icon(Icons.fitness_center_rounded, size: 18),
          ),
          items: loggedExercises
              .map(
                (e) => DropdownMenuItem(
                  value: e.id,
                  child: Text(e.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _selectedExerciseId = v),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _ChipToggle(
              label: 'Peso Máx',
              selected: _chartMode == 0,
              color: AppColors.primary,
              onTap: () => setState(() => _chartMode = 0),
            ),
            const SizedBox(width: 8),
            _ChipToggle(
              label: '1RM Estimado',
              selected: _chartMode == 1,
              color: AppColors.amber,
              onTap: () => setState(() => _chartMode = 1),
            ),
            const SizedBox(width: 8),
            _ChipToggle(
              label: 'Volumen',
              selected: _chartMode == 2,
              color: AppColors.secondary,
              onTap: () => setState(() => _chartMode = 2),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TrendLineChart(
              points: chartPoints,
              accentColor: accent,
              unitSuffix: suffix,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Sesiones de este ejercicio',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 8),
        ...history.reversed.map(
          (p) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Text(
                  Formatters.fullDate(p.date),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '${Formatters.weight(p.maxWeight)}$unit × ${p.bestReps}',
                  style: monoStyle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '1RM ${Formatters.weight(p.estimated1RM)}',
                  style: monoStyle.copyWith(
                    fontSize: 11.5,
                    color: AppColors.amber,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrsTab(List<ExercisePR> prs, String unit) {
    if (prs.isEmpty) {
      return const _EmptyProgressState(
        icon: Icons.emoji_events_outlined,
        title: 'Sin récords registrados todavía',
        subtitle:
            'Cada vez que superes tu peso máximo o tu 1RM estimado en un ejercicio, lo guardaremos aquí automáticamente.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: prs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final pr = prs[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: i < 3
                      ? AppColors.amberSoft
                      : pr.muscleGroup.color.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  i < 3 ? Icons.workspace_premium_rounded : pr.muscleGroup.icon,
                  color: i < 3 ? AppColors.amber : pr.muscleGroup.color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pr.exerciseName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pr.muscleGroup.label} · ${Formatters.shortDate(pr.date)}',
                      style: const TextStyle(
                        fontSize: 12,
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
                    '${Formatters.weight(pr.maxWeight)} $unit × ${pr.repsAtMaxWeight}',
                    style: monoStyle.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    '1RM: ${Formatters.weight(pr.estimated1RM)} $unit',
                    style: monoStyle.copyWith(
                      fontSize: 11.5,
                      color: AppColors.amber,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryTab(List<WorkoutSession> sessions, String unit) {
    if (sessions.isEmpty) {
      return const _EmptyProgressState(
        icon: Icons.history_rounded,
        title: 'Historial vacío',
        subtitle: 'Tus entrenamientos completados quedarán guardados aquí y listos para subir a Google Sheets.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      itemCount: sessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final s = sessions[i];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            shape: const Border(),
            title: Text(
              s.routineName,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            subtitle: Text(
              '${Formatters.fullDate(s.startedAt)} · ${Formatters.durationLabel(s.durationSeconds)} · ${Formatters.volume(s.totalVolume, unit)}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  s.syncedToSheets
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_queue_rounded,
                  size: 16,
                  color: s.syncedToSheets
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more_rounded),
              ],
            ),
            children: [
              const Divider(),
              const SizedBox(height: 8),
              ...s.exercises.map(
                (ex) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.exerciseName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: ex.sets
                            .where((st) => st.completed)
                            .map(
                              (st) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceAlt,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'S${st.setNumber}: ${Formatters.weight(st.weight)}$unit×${st.reps}',
                                  style: monoStyle.copyWith(
                                    fontSize: 11.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              if (s.notes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Nota: ${s.notes}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => widget.store.deleteSession(s.id),
                  style: TextButton.styleFrom(foregroundColor: AppColors.coral),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: const Text('Eliminar sesión'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ChipToggle({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.18) : AppColors.surface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? color : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? color : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyProgressState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyProgressState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, size: 32, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
