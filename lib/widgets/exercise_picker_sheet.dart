import 'package:flutter/material.dart';

import '../models/gym_models.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import 'exercise_visual.dart';

Future<Exercise?> showExercisePickerSheet(
  BuildContext context,
  GymStore store,
) {
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ExercisePickerSheet(store: store),
  );
}

class _ExercisePickerSheet extends StatefulWidget {
  final GymStore store;
  const _ExercisePickerSheet({required this.store});

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  String _query = '';
  MuscleGroup? _selectedGroup;

  Future<void> _openCreateCustomDialog() async {
    final nameCtrl = TextEditingController(text: _query.trim());
    final equipCtrl = TextEditingController(text: 'Libre');
    final imageUrlCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    MuscleGroup group = _selectedGroup ?? MuscleGroup.pecho;

    final created = await showDialog<Exercise>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text(
            'Nuevo ejercicio',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del ejercicio',
                    hintText: 'Ej. Press inclinado en máquina Smith',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MuscleGroup>(
                  value: group,
                  dropdownColor: AppColors.surfaceAlt,
                  decoration: const InputDecoration(labelText: 'Grupo muscular'),
                  items: MuscleGroup.values
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m.label),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => group = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: equipCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Equipo',
                    hintText: 'Barra, Mancuernas, Polea, Máquina...',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: imageUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'URL de imagen / GIF (opcional)',
                    hintText: 'https://... (si lo dejas vacío usa diagrama)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Guía / notas (opcional)',
                    hintText: 'Cómo ejecutarlo correctamente...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ex = await widget.store.addCustomExercise(
                  name: nameCtrl.text.trim(),
                  muscleGroup: group,
                  equipment: equipCtrl.text.trim(),
                  imageUrl: imageUrlCtrl.text,
                  instructions: notesCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx, ex);
              },
              child: const Text('Crear y elegir'),
            ),
          ],
        ),
      ),
    );

    if (created != null && mounted) {
      Navigator.pop(context, created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.store.exercises.where((e) {
      final matchesGroup =
          _selectedGroup == null || e.muscleGroup == _selectedGroup;
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.equipment.toLowerCase().contains(q) ||
          e.muscleGroup.label.toLowerCase().contains(q);
      return matchesGroup && matchesQuery;
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Elegir ejercicio',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openCreateCustomDialog,
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Nuevo'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.textSecondary),
                hintText: 'Buscar press, sentadilla, polea...',
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('Todos'),
                    selected: _selectedGroup == null,
                    onSelected: (_) => setState(() => _selectedGroup = null),
                    selectedColor: AppColors.primarySoft,
                    labelStyle: TextStyle(
                      color: _selectedGroup == null
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    side: BorderSide(
                      color: _selectedGroup == null
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    backgroundColor: AppColors.surfaceAlt,
                  ),
                ),
                ...MuscleGroup.values.map((m) {
                  final selected = _selectedGroup == m;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(m.label),
                      selected: selected,
                      onSelected: (_) => setState(
                        () => _selectedGroup = selected ? null : m,
                      ),
                      selectedColor: m.color.withOpacity(0.18),
                      labelStyle: TextStyle(
                        color: selected ? m.color : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                        color: selected ? m.color : AppColors.border,
                      ),
                      backgroundColor: AppColors.surfaceAlt,
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Divider(),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off_rounded,
                              size: 40, color: AppColors.textMuted),
                          const SizedBox(height: 10),
                          const Text(
                            'No encontramos ese ejercicio',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _openCreateCustomDialog,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Crearlo ahora'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (ctx, i) {
                      final ex = filtered[i];
                      return Material(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.pop(context, ex),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                ExerciseThumbnail.fromExercise(
                                  ex,
                                  width: 52,
                                  height: 52,
                                  borderRadius: 12,
                                  showZoomIcon: true,
                                  onTap: () => showExerciseGuideSheet(
                                    context,
                                    widget.store,
                                    ex,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ex.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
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
                                const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
