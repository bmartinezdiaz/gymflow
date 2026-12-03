import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class ChartPoint {
  final DateTime date;
  final double value;
  final String? subtitle;

  const ChartPoint({
    required this.date,
    required this.value,
    this.subtitle,
  });
}

class TrendLineChart extends StatelessWidget {
  final List<ChartPoint> points;
  final Color accentColor;
  final String unitSuffix;
  final double height;

  const TrendLineChart({
    super.key,
    required this.points,
    required this.accentColor,
    required this.unitSuffix,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text(
            'Aún no hay suficientes datos para graficar.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    final values = points.map((p) => p.value).toList();
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final first = points.first;
    final last = points.last;
    final delta = last.value - first.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${Formatters.weight(last.value)} $unitSuffix',
              style: monoStyle.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 10),
            if (points.length >= 2)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (delta >= 0 ? AppColors.primary : AppColors.coral)
                      .withOpacity(0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${delta >= 0 ? '+' : ''}${Formatters.weight(delta)} $unitSuffix',
                  style: monoStyle.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: delta >= 0 ? AppColors.primary : AppColors.coral,
                  ),
                ),
              ),
            const Spacer(),
            Text(
              'Máx: ${Formatters.weight(maxVal)}',
              style: monoStyle.copyWith(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendChartPainter(
              points: points,
              accent: accentColor,
              minVal: minVal,
              maxVal: maxVal,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              Formatters.shortDate(first.date),
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            if (points.length > 2)
              Text(
                Formatters.shortDate(points[points.length ~/ 2].date),
                style:
                    const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            Text(
              Formatters.shortDate(last.date),
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<ChartPoint> points;
  final Color accent;
  final double minVal;
  final double maxVal;

  const _TrendChartPainter({
    required this.points,
    required this.accent,
    required this.minVal,
    required this.maxVal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 38.0;
    const padRight = 10.0;
    const padTop = 14.0;
    const padBottom = 12.0;

    final chartW = size.width - padLeft - padRight;
    final chartH = size.height - padTop - padBottom;
    if (chartW <= 0 || chartH <= 0) return;

    final range = (maxVal - minVal).abs();
    final effectiveMin = range < 0.01 ? (minVal - 2).clamp(0.0, double.infinity) : minVal - range * 0.12;
    final effectiveMax = range < 0.01 ? maxVal + 2 : maxVal + range * 0.12;
    final span = (effectiveMax - effectiveMin).abs() < 0.01 ? 1.0 : (effectiveMax - effectiveMin);

    // Horizontal grid lines + Y labels
    final gridPaint = Paint()
      ..color = AppColors.border.withOpacity(0.65)
      ..strokeWidth = 1;

    for (int i = 0; i <= 2; i++) {
      final frac = i / 2.0;
      final y = padTop + chartH * frac;
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );
      final labelVal = effectiveMax - span * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: Formatters.weight(labelVal),
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 10,
            color: AppColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: padLeft - 6);
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // Coordinates
    final offsets = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? padLeft + chartW / 2
          : padLeft + (chartW * i / (points.length - 1));
      final norm = ((points[i].value - effectiveMin) / span).clamp(0.0, 1.0);
      final y = padTop + chartH * (1 - norm);
      offsets.add(Offset(x, y));
    }

    // Build smooth path
    final linePath = Path();
    if (offsets.length == 1) {
      linePath.moveTo(offsets.first.dx, offsets.first.dy);
    } else {
      linePath.moveTo(offsets.first.dx, offsets.first.dy);
      for (int i = 0; i < offsets.length - 1; i++) {
        final p0 = offsets[i];
        final p1 = offsets[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }
    }

    // Fill area under line
    if (offsets.length >= 2) {
      final areaPath = Path.from(linePath)
        ..lineTo(offsets.last.dx, padTop + chartH)
        ..lineTo(offsets.first.dx, padTop + chartH)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withOpacity(0.32),
            accent.withOpacity(0.0),
          ],
        ).createShader(Rect.fromLTWH(padLeft, padTop, chartW, chartH));
      canvas.drawPath(areaPath, fillPaint);

      final linePaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }

    // Data point dots
    final dotFill = Paint()..color = accent;
    final dotRing = Paint()..color = AppColors.surface;
    for (int i = 0; i < offsets.length; i++) {
      final isLast = i == offsets.length - 1;
      canvas.drawCircle(offsets[i], isLast ? 6.5 : 4.2, dotRing);
      canvas.drawCircle(offsets[i], isLast ? 4.5 : 2.8, dotFill);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.accent != accent;
  }
}
