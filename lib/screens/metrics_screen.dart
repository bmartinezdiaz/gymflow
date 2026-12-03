import 'package:flutter/material.dart';

import '../state/gym_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/trend_line_chart.dart';

class MetricsScreen extends StatelessWidget {
  final GymStore store;
  const MetricsScreen({super.key, required this.store});

  Future<void> _openAddMetricSheet(BuildContext context) async {
    final unit = store.settings.weightUnit;
    final last = store.metrics.isNotEmpty ? store.metrics.first : null;

    final weightCtrl = TextEditingController(
      text: last != null ? Formatters.weight(last.weight) : '',
    );
    final fatCtrl = TextEditingController(
      text: last?.bodyFatPercent != null
          ? Formatters.weight(last!.bodyFatPercent!)
          : '',
    );
    final waistCtrl = TextEditingController();
    final chestCtrl = TextEditingController();
    final armCtrl = TextEditingController();
    final thighCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    double? parseNum(String raw) {
      final clean = raw.trim().replaceAll(',', '.');
      if (clean.isEmpty) return null;
      return double.tryParse(clean);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Registrar peso y medidas',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: weightCtrl,
                      autofocus: true,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Peso corporal ($unit)*',
                        hintText: '75.5',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: fatCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: '% Grasa (opc.)',
                        hintText: '16.5',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: waistCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Cintura (cm)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: chestCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Pecho (cm)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: armCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Brazo (cm)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: thighCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Muslo (cm)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Notas (opcional)',
                  hintText: 'Ej. En ayunas',
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final w = parseNum(weightCtrl.text);
                    if (w == null || w <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ingresa un peso corporal válido.'),
                        ),
                      );
                      return;
                    }
                    await store.addBodyMetric(
                      weight: w,
                      bodyFatPercent: parseNum(fatCtrl.text),
                      waistCm: parseNum(waistCtrl.text),
                      chestCm: parseNum(chestCtrl.text),
                      armCm: parseNum(armCtrl.text),
                      thighCm: parseNum(thighCtrl.text),
                      notes: notesCtrl.text,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Guardar registro'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unit = store.settings.weightUnit;
    final metrics = store.metrics;
    final ordered = List.of(metrics)..sort((a, b) => a.date.compareTo(b.date));
    final latest = metrics.isNotEmpty ? metrics.first : null;

    final chartPoints = ordered
        .map((m) => ChartPoint(date: m.date, value: m.weight))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Peso y Medidas',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _openAddMetricSheet(context),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Registrar'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EVOLUCIÓN DE PESO CORPORAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TrendLineChart(
                  points: chartPoints,
                  accentColor: AppColors.secondary,
                  unitSuffix: unit,
                ),
              ],
            ),
          ),
        ),
        if (latest != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (latest.bodyFatPercent != null)
                _MeasurePill('Grasa', '${Formatters.weight(latest.bodyFatPercent!)}%'),
              if (latest.waistCm != null)
                _MeasurePill('Cintura', '${Formatters.weight(latest.waistCm!)} cm'),
              if (latest.chestCm != null)
                _MeasurePill('Pecho', '${Formatters.weight(latest.chestCm!)} cm'),
              if (latest.armCm != null)
                _MeasurePill('Brazo', '${Formatters.weight(latest.armCm!)} cm'),
              if (latest.thighCm != null)
                _MeasurePill('Muslo', '${Formatters.weight(latest.thighCm!)} cm'),
            ],
          ),
        ],
        const SizedBox(height: 20),
        const Text(
          'Historial de registros',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (metrics.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.monitor_weight_outlined,
                      size: 38, color: AppColors.textMuted),
                  const SizedBox(height: 10),
                  const Text(
                    'Aún no has registrado tu peso corporal',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Lleva un control semanal para ver tu tendencia junto a tus rutinas en Google Sheets.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => _openAddMetricSheet(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Primer registro'),
                  ),
                ],
              ),
            ),
          )
        else
          ...metrics.map((m) {
            final extras = <String>[
              if (m.bodyFatPercent != null)
                '${Formatters.weight(m.bodyFatPercent!)}% grasa',
              if (m.waistCm != null)
                'Cintura ${Formatters.weight(m.waistCm!)}cm',
              if (m.armCm != null) 'Brazo ${Formatters.weight(m.armCm!)}cm',
              if (m.chestCm != null) 'Pecho ${Formatters.weight(m.chestCm!)}cm',
            ];
            return Container(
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
                          '${Formatters.weight(m.weight)} $unit',
                          style: monoStyle.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.fullDate(m.date),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (extras.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              extras.join(' · '),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    m.syncedToSheets
                        ? Icons.cloud_done_rounded
                        : Icons.cloud_queue_rounded,
                    size: 16,
                    color: m.syncedToSheets
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 19, color: AppColors.coral),
                    onPressed: () => store.deleteBodyMetric(m.id),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _MeasurePill extends StatelessWidget {
  final String label;
  final String value;
  const _MeasurePill(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontFamily: 'Plus Jakarta Sans', fontSize: 12),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            TextSpan(
              text: value,
              style: monoStyle.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
