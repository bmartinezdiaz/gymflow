import 'package:flutter/material.dart';

import '../models/gym_models.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../widgets/exercise_picker_sheet.dart';
import '../widgets/exercise_visual.dart';

class RoutineEditorScreen extends StatefulWidget {
  final GymStore store;
  final RoutineTemplate? existing;

  const RoutineEditorScreen({
    super.key,
    required this.store,
    this.existing,
  });

  @override
  State<RoutineEditorScreen> createState() => _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  static const _accentPalette = [
    0xFF22C55E,
    0xFF38BDF8,
    0xFFF59E0B,
    0xFFA78BFA,
    0xFFFB7185,
    0xFF2DD4BF,
  ];

  late TextEditingController _nameCtrl;
  late TextEditingController _subtitleCtrl;
  late int _accentValue;
  late List<RoutineExercise> _items;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _nameCtrl = TextEditingController(text: r?.name ?? '');
    _subtitleCtrl = TextEditingController(text: r?.subtitle ?? '');
    _accentValue = r?.accentValue ?? _accentPalette.first;
    _items = List.of(r?.exercises ?? const []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subtitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    final ex = await showExercisePickerSheet(context, widget.store);
    if (ex == null) return;
    setState(() {
      _items.add(RoutineExercise(
        exerciseId: ex.id,
        targetSets: 3,
        targetReps: '8-12',
        restSeconds: widget.store.settings.defaultRestSeconds,
      ));
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ponle un nombre a tu rutina.')),
      );
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega al menos un ejercicio.')),
      );
      return;
    }

    final template = RoutineTemplate(
      id: widget.existing?.id ?? 'rt_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      subtitle: _subtitleCtrl.text.trim(),
      accentValue: _accentValue,
      exercises: _items,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    await widget.store.saveRoutine(template);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar rutina' : 'Nueva rutina'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: const Color(0xFF04120A),
              ),
              child: const Text(
                'Guardar',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la rutina',
                      hintText: 'Ej. Torso A, Pecho y Tríceps, Full Body',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _subtitleCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Enfoque / descripción corta (opcional)',
                      hintText: 'Ej. Fuerza + Hipertrofia',
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Color identificador',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: _accentPalette.map((hex) {
                      final selected = _accentValue == hex;
                      return GestureDetector(
                        onTap: () => setState(() => _accentValue = hex),
                        child: Container(
                          width: 34,
                          height: 34,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: Color(hex),
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(color: Colors.white, width: 3)
                                : null,
                          ),
                          child: selected
                              ? const Icon(Icons.check_rounded,
                                  size: 18, color: Color(0xFF081018))
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Ejercicios (${_items.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _addExercise,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Agregar'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Icon(Icons.fitness_center_rounded,
                      size: 36, color: AppColors.textMuted),
                  const SizedBox(height: 8),
                  const Text(
                    'Agrega los ejercicios de tu rutina',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Elegir ejercicio'),
                  ),
                ],
              ),
            )
          else
            ...List.generate(_items.length, (i) {
              final item = _items[i];
              final ex = widget.store.findExerciseById(item.exerciseId);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (ex != null)
                          ExerciseThumbnail.fromExercise(
                            ex,
                            width: 48,
                            height: 48,
                            borderRadius: 12,
                            showZoomIcon: true,
                            onTap: () => showExerciseGuideSheet(
                              context,
                              widget.store,
                              ex,
                            ),
                          )
                        else
                          Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Color(_accentValue).withOpacity(0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: monoStyle.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(_accentValue),
                              ),
                            ),
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. ${ex?.name ?? item.exerciseId}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              if (ex != null)
                                Text(
                                  '${ex.muscleGroup.label} · ${ex.equipment}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (i > 0)
                          IconButton(
                            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                final moved = _items.removeAt(i);
                                _items.insert(i - 1, moved);
                              });
                            },
                          ),
                        if (i < _items.length - 1)
                          IconButton(
                            icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                final moved = _items.removeAt(i);
                                _items.insert(i + 1, moved);
                              });
                            },
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 19, color: AppColors.coral),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _items.removeAt(i)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StepperBox(
                            label: 'Series',
                            value: '${item.targetSets}',
                            onDec: item.targetSets > 1
                                ? () => setState(() {
                                      _items[i] = item.copyWith(
                                          targetSets: item.targetSets - 1);
                                    })
                                : null,
                            onInc: item.targetSets < 12
                                ? () => setState(() {
                                      _items[i] = item.copyWith(
                                          targetSets: item.targetSets + 1);
                                    })
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StepperBox(
                            label: 'Descanso',
                            value: '${item.restSeconds}s',
                            onDec: item.restSeconds > 30
                                ? () => setState(() {
                                      _items[i] = item.copyWith(
                                          restSeconds: item.restSeconds - 15);
                                    })
                                : null,
                            onInc: item.restSeconds < 300
                                ? () => setState(() {
                                      _items[i] = item.copyWith(
                                          restSeconds: item.restSeconds + 15);
                                    })
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExercise,
        backgroundColor: AppColors.surfaceAlt,
        foregroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Agregar ejercicio',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _StepperBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onDec;
  final VoidCallback? onInc;

  const _StepperBox({
    required this.label,
    required this.value,
    this.onDec,
    this.onInc,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: monoStyle.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: onDec,
            icon: const Icon(Icons.remove_rounded, size: 16),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
          IconButton(
            onPressed: onInc,
            icon: const Icon(Icons.add_rounded, size: 16),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }
}
