import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../data/default_data.dart';
import '../models/gym_models.dart';
import '../state/gym_store.dart';
import '../theme/app_theme.dart';

/// Displays an exercise visual card: custom network image/GIF if provided,
/// otherwise a crisp, offline-ready biomechanical posture illustration tailored
/// to each exercise so users never confuse movements.
class ExerciseThumbnail extends StatelessWidget {
  final String exerciseId;
  final MuscleGroup muscleGroup;
  final String? imageUrl;
  final double width;
  final double height;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool showZoomIcon;

  const ExerciseThumbnail({
    super.key,
    required this.exerciseId,
    required this.muscleGroup,
    this.imageUrl,
    this.width = 58,
    this.height = 58,
    this.borderRadius = 14,
    this.onTap,
    this.showZoomIcon = false,
  });

  factory ExerciseThumbnail.fromExercise(
    Exercise exercise, {
    double width = 58,
    double height = 58,
    double borderRadius = 14,
    VoidCallback? onTap,
    bool showZoomIcon = false,
  }) {
    return ExerciseThumbnail(
      exerciseId: exercise.id,
      muscleGroup: exercise.muscleGroup,
      imageUrl: exercise.imageUrl,
      width: width,
      height: height,
      borderRadius: borderRadius,
      onTap: onTap,
      showZoomIcon: showZoomIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = muscleGroup.color;
    final hasCustomUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;

    Widget visual = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.95,
          colors: [
            accent.withOpacity(0.24),
            AppColors.surfaceAlt,
          ],
        ),
        border: Border.all(
          color: accent.withOpacity(0.38),
          width: 1.1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasCustomUrl)
            Image.network(
              imageUrl!.trim(),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CustomPaint(
                painter: _ExerciseDiagramPainter(
                  exerciseId: exerciseId,
                  muscleGroup: muscleGroup,
                ),
              ),
            )
          else
            CustomPaint(
              painter: _ExerciseDiagramPainter(
                exerciseId: exerciseId,
                muscleGroup: muscleGroup,
              ),
            ),
          if (showZoomIcon)
            Positioned(
              right: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: AppColors.bg.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.visibility_rounded,
                  size: 11,
                  color: accent,
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: visual);
    }
    return visual;
  }
}

/// Opens a full visual exercise guide sheet with large posture diagram,
/// technique cues in Spanish, and optional custom photo/note editor.
Future<void> showExerciseGuideSheet(
  BuildContext context,
  GymStore store,
  Exercise exercise,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _ExerciseGuideSheet(store: store, exerciseId: exercise.id),
  );
}

class _ExerciseGuideSheet extends StatefulWidget {
  final GymStore store;
  final String exerciseId;

  const _ExerciseGuideSheet({
    required this.store,
    required this.exerciseId,
  });

  @override
  State<_ExerciseGuideSheet> createState() => _ExerciseGuideSheetState();
}

class _ExerciseGuideSheetState extends State<_ExerciseGuideSheet> {
  bool _editing = false;
  late TextEditingController _urlCtrl;
  late TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    final ex = widget.store.findExerciseById(widget.exerciseId);
    _urlCtrl = TextEditingController(text: ex?.imageUrl ?? '');
    _notesCtrl = TextEditingController(
      text: (ex?.instructions.isNotEmpty ?? false)
          ? ex!.instructions
          : DefaultData.instructionsFor(widget.exerciseId),
    );
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final ex = widget.store.findExerciseById(widget.exerciseId);
        if (ex == null) return const SizedBox.shrink();

        final guideText = ex.instructions.isNotEmpty
            ? ex.instructions
            : DefaultData.instructionsFor(ex.id);
        final accent = ex.muscleGroup.color;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ex.name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _TagChip(
                                icon: ex.muscleGroup.icon,
                                label: ex.muscleGroup.label,
                                color: accent,
                              ),
                              _TagChip(
                                icon: Icons.handyman_outlined,
                                label: ex.equipment,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _editing = !_editing),
                      tooltip: 'Personalizar foto o notas',
                      icon: Icon(
                        _editing ? Icons.close_rounded : Icons.edit_outlined,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: ExerciseThumbnail.fromExercise(
                    ex,
                    width: double.infinity,
                    height: 210,
                    borderRadius: 20,
                  ),
                ),
                const SizedBox(height: 16),
                if (_editing) ...[
                  TextField(
                    controller: _urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'URL de imagen o GIF propio (opcional)',
                      hintText: 'https://... (deja vacío para usar diagrama)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Guía / notas personales',
                      hintText: 'Ej. Asiento en punto 4, bajar en 3 segundos...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await widget.store.updateExerciseDetails(
                          ex.id,
                          imageUrl: _urlCtrl.text,
                          instructions: _notesCtrl.text.trim(),
                        );
                        setState(() => _editing = false);
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Guardar personalización'),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.tips_and_updates_rounded,
                                size: 17, color: accent),
                            const SizedBox(width: 7),
                            Text(
                              'Cómo hacerlo correctamente',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          guideText.isNotEmpty
                              ? guideText
                              : 'Mantén control total en cada repetición, postura estable y rango completo de movimiento.',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                            height: 1.48,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Entendido'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TagChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _TagChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom vector biomechanical diagram renderer for each exercise ID.
/// Draws posture, equipment (bench, barbell, dumbbells, cables, machines),
/// active muscle highlight, and movement arrows cleanly at any scale.
class _ExerciseDiagramPainter extends CustomPainter {
  final String exerciseId;
  final MuscleGroup muscleGroup;

  const _ExerciseDiagramPainter({
    required this.exerciseId,
    required this.muscleGroup,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Normalize to a 100x100 virtual canvas centered nicely in any aspect ratio
    final side = math.min(size.width, size.height);
    final dx = (size.width - side) / 2;
    final dy = (size.height - side) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(side / 100.0, side / 100.0);

    final accent = muscleGroup.color;

    // Subtle gym floor line
    final floorPaint = Paint()
      ..color = AppColors.border.withOpacity(0.85)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(10, 88), const Offset(90, 88), floorPaint);

    // Draw specific exercise scene
    switch (exerciseId) {
      case 'ex_bench_bar':
        _drawBenchBar(canvas, accent);
        break;
      case 'ex_incline_db':
        _drawInclineDb(canvas, accent);
        break;
      case 'ex_cable_fly':
        _drawCableFly(canvas, accent);
        break;
      case 'ex_chest_press':
        _drawChestPressMachine(canvas, accent);
        break;
      case 'ex_dips':
        _drawDips(canvas, accent);
        break;
      case 'ex_pullups':
        _drawPullups(canvas, accent);
        break;
      case 'ex_lat_pulldown':
        _drawLatPulldown(canvas, accent);
        break;
      case 'ex_barbell_row':
        _drawBarbellRow(canvas, accent);
        break;
      case 'ex_seated_row':
        _drawSeatedRow(canvas, accent);
        break;
      case 'ex_db_row':
        _drawDbRow(canvas, accent);
        break;
      case 'ex_deadlift':
        _drawDeadlift(canvas, accent, isRdl: false);
        break;
      case 'ex_squat':
        _drawSquat(canvas, accent);
        break;
      case 'ex_leg_press':
        _drawLegPress(canvas, accent);
        break;
      case 'ex_rdl':
        _drawDeadlift(canvas, accent, isRdl: true);
        break;
      case 'ex_leg_ext':
        _drawLegExtension(canvas, accent);
        break;
      case 'ex_leg_curl':
        _drawLegCurl(canvas, accent);
        break;
      case 'ex_bulgarian':
        _drawBulgarian(canvas, accent);
        break;
      case 'ex_hip_thrust':
        _drawHipThrust(canvas, accent);
        break;
      case 'ex_calf_raise':
        _drawCalfRaise(canvas, accent);
        break;
      case 'ex_ohp':
        _drawOverheadPress(canvas, accent, seated: false);
        break;
      case 'ex_db_shoulder':
        _drawOverheadPress(canvas, accent, seated: true);
        break;
      case 'ex_lat_raise':
        _drawLateralRaise(canvas, accent);
        break;
      case 'ex_face_pull':
        _drawFacePull(canvas, accent);
        break;
      case 'ex_rear_delt':
        _drawRearDelt(canvas, accent);
        break;
      case 'ex_bicep_bar':
        _drawBicepCurl(canvas, accent, style: 0);
        break;
      case 'ex_hammer':
        _drawBicepCurl(canvas, accent, style: 1);
        break;
      case 'ex_incline_curl':
        _drawInclineCurl(canvas, accent);
        break;
      case 'ex_tricep_push':
        _drawTricepPushdown(canvas, accent);
        break;
      case 'ex_skullcrusher':
        _drawSkullcrusher(canvas, accent);
        break;
      case 'ex_overhead_tri':
        _drawOverheadTri(canvas, accent);
        break;
      case 'ex_plank':
        _drawPlank(canvas, accent);
        break;
      case 'ex_cable_crunch':
        _drawCableCrunch(canvas, accent);
        break;
      case 'ex_leg_raise':
        _drawHangingLegRaise(canvas, accent);
        break;
      case 'ex_treadmill':
        _drawTreadmill(canvas, accent);
        break;
      default:
        _drawFallbackForGroup(canvas, accent);
    }

    canvas.restore();
  }

  // ---- Shared Drawing Primitives ----
  Paint _bodyPaint({double width = 5.2}) => Paint()
    ..color = const Color(0xFFE2E8F0)
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  Paint _equipPaint({double width = 3.2}) => Paint()
    ..color = const Color(0xFF64748B)
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  Paint _accentPaint({double width = 3.4}) => Paint()
    ..color = muscleGroup.color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;

  void _head(Canvas c, Offset center, {double r = 6.2}) {
    c.drawCircle(center, r, Paint()..color = const Color(0xFFE2E8F0));
  }

  void _glow(Canvas c, Offset center, Color accent, {double r = 10}) {
    c.drawCircle(
      center,
      r,
      Paint()..color = accent.withOpacity(0.32),
    );
    c.drawCircle(
      center,
      r * 0.45,
      Paint()..color = accent,
    );
  }

  void _barbell(Canvas c, Offset a, Offset b, Color accent) {
    c.drawLine(a, b, _accentPaint(width: 3.0));
    final dir = (b - a);
    final len = dir.distance;
    if (len < 1) return;
    final perp = Offset(-dir.dy / len, dir.dx / len) * 6.5;
    final platePaint = Paint()
      ..color = accent
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    c.drawLine(a - perp, a + perp, platePaint);
    c.drawLine(b - perp, b + perp, platePaint);
  }

  void _plate(Canvas c, Offset center, Color accent, {double r = 6.5}) {
    c.drawCircle(center, r, Paint()..color = accent);
    c.drawCircle(center, r * 0.35, Paint()..color = AppColors.surfaceAlt);
  }

  void _dumbbell(Canvas c, Offset center, Color accent, {bool vertical = false}) {
    final d = vertical ? const Offset(0, 4.5) : const Offset(4.5, 0);
    c.drawLine(center - d, center + d, _accentPaint(width: 2.6));
    c.drawCircle(center - d, 3.0, Paint()..color = accent);
    c.drawCircle(center + d, 3.0, Paint()..color = accent);
  }

  void _arrow(Canvas c, Offset from, Offset to, Color accent) {
    final p = Paint()
      ..color = accent
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    c.drawLine(from, to, p);
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const headLen = 5.5;
    c.drawLine(
      to,
      Offset(
        to.dx - headLen * math.cos(angle - 0.55),
        to.dy - headLen * math.sin(angle - 0.55),
      ),
      p,
    );
    c.drawLine(
      to,
      Offset(
        to.dx - headLen * math.cos(angle + 0.55),
        to.dy - headLen * math.sin(angle + 0.55),
      ),
      p,
    );
  }

  void _flatBench(Canvas c, double y) {
    final eq = _equipPaint(width: 4.0);
    c.drawLine(Offset(18, y), Offset(74, y), eq);
    c.drawLine(Offset(26, y), const Offset(26, 88), _equipPaint(width: 3.0));
    c.drawLine(Offset(66, y), const Offset(66, 88), _equipPaint(width: 3.0));
  }

  // ---- PECHO ----
  void _drawBenchBar(Canvas c, Color accent) {
    _flatBench(c, 68);
    // Supine athlete
    _head(c, const Offset(25, 59));
    c.drawLine(const Offset(33, 62), const Offset(63, 62), _bodyPaint(width: 6.2)); // torso
    c.drawLine(const Offset(63, 62), const Offset(76, 70), _bodyPaint()); // thigh
    c.drawLine(const Offset(76, 70), const Offset(76, 86), _bodyPaint()); // shin
    _glow(c, const Offset(44, 60), accent, r: 8);
    // Arms pressing barbell up
    c.drawLine(const Offset(42, 60), const Offset(42, 34), _bodyPaint(width: 4.5));
    _plate(c, const Offset(42, 30), accent, r: 7.5);
    _arrow(c, const Offset(57, 46), const Offset(57, 24), accent);
  }

  void _drawInclineDb(Canvas c, Color accent) {
    // 35° Incline bench
    c.drawLine(const Offset(22, 42), const Offset(54, 70), _equipPaint(width: 4.2));
    c.drawLine(const Offset(54, 70), const Offset(72, 70), _equipPaint(width: 4.0));
    c.drawLine(const Offset(32, 52), const Offset(28, 88), _equipPaint(width: 3.0));
    c.drawLine(const Offset(66, 70), const Offset(66, 88), _equipPaint(width: 3.0));
    // Athlete
    _head(c, const Offset(30, 34));
    c.drawLine(const Offset(36, 42), const Offset(56, 64), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(56, 64), const Offset(74, 72), _bodyPaint());
    c.drawLine(const Offset(74, 72), const Offset(76, 86), _bodyPaint());
    _glow(c, const Offset(44, 49), accent, r: 8);
    c.drawLine(const Offset(42, 46), const Offset(48, 22), _bodyPaint(width: 4.4));
    _dumbbell(c, const Offset(48, 20), accent);
    _arrow(c, const Offset(63, 42), const Offset(63, 20), accent);
  }

  void _drawCableFly(Canvas c, Color accent) {
    // Dual cable towers
    c.drawLine(const Offset(14, 16), const Offset(14, 88), _equipPaint(width: 3.4));
    c.drawLine(const Offset(86, 16), const Offset(86, 88), _equipPaint(width: 3.4));
    // Cables
    final cable = Paint()
      ..color = accent.withOpacity(0.75)
      ..strokeWidth = 1.7;
    c.drawLine(const Offset(14, 34), const Offset(34, 44), cable);
    c.drawLine(const Offset(86, 34), const Offset(66, 44), cable);
    // Front view athlete
    _head(c, const Offset(50, 26));
    c.drawLine(const Offset(50, 34), const Offset(50, 60), _bodyPaint(width: 6.4));
    c.drawLine(const Offset(50, 60), const Offset(42, 86), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(50, 60), const Offset(58, 86), _bodyPaint(width: 4.6));
    _glow(c, const Offset(50, 42), accent, r: 8);
    // Wide hugging arms
    c.drawLine(const Offset(46, 39), const Offset(34, 44), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(54, 39), const Offset(66, 44), _bodyPaint(width: 4.2));
    _arrow(c, const Offset(28, 56), const Offset(44, 56), accent);
    _arrow(c, const Offset(72, 56), const Offset(56, 56), accent);
  }

  void _drawChestPressMachine(Canvas c, Color accent) {
    // Vertical backrest + seat
    c.drawLine(const Offset(28, 30), const Offset(28, 68), _equipPaint(width: 4.2));
    c.drawLine(const Offset(28, 68), const Offset(52, 68), _equipPaint(width: 4.2));
    c.drawLine(const Offset(38, 68), const Offset(38, 88), _equipPaint(width: 3.0));
    // Seated athlete
    _head(c, const Offset(36, 26));
    c.drawLine(const Offset(36, 34), const Offset(36, 62), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(36, 62), const Offset(56, 66), _bodyPaint());
    c.drawLine(const Offset(56, 66), const Offset(58, 86), _bodyPaint());
    _glow(c, const Offset(41, 43), accent, r: 8);
    // Horizontal push arm + machine handle
    c.drawLine(const Offset(38, 42), const Offset(68, 42), _bodyPaint(width: 4.5));
    c.drawLine(const Offset(68, 32), const Offset(68, 52), _accentPaint(width: 3.6));
    _arrow(c, const Offset(56, 26), const Offset(78, 26), accent);
  }

  void _drawDips(Canvas c, Color accent) {
    // Parallel bars
    c.drawLine(const Offset(28, 52), const Offset(72, 52), _equipPaint(width: 3.8));
    c.drawLine(const Offset(34, 52), const Offset(34, 88), _equipPaint(width: 3.2));
    c.drawLine(const Offset(66, 52), const Offset(66, 88), _equipPaint(width: 3.2));
    // Suspended athlete leaning slightly forward
    _head(c, const Offset(55, 22));
    c.drawLine(const Offset(52, 30), const Offset(46, 58), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(46, 58), const Offset(46, 74), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(46, 74), const Offset(39, 78), _bodyPaint(width: 4.4));
    _glow(c, const Offset(51, 39), accent, r: 8);
    c.drawLine(const Offset(51, 34), const Offset(50, 52), _bodyPaint(width: 4.4));
    _arrow(c, const Offset(74, 42), const Offset(74, 22), accent);
  }

  // ---- ESPALDA ----
  void _drawPullups(Canvas c, Color accent) {
    // Top pull-up bar
    c.drawLine(const Offset(18, 16), const Offset(82, 16), _equipPaint(width: 4.0));
    c.drawLine(const Offset(20, 16), const Offset(20, 88), _equipPaint(width: 2.6));
    c.drawLine(const Offset(80, 16), const Offset(80, 88), _equipPaint(width: 2.6));
    // Athlete hanging & pulling
    _head(c, const Offset(50, 32));
    c.drawLine(const Offset(50, 40), const Offset(50, 64), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(50, 64), const Offset(46, 82), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(50, 64), const Offset(54, 82), _bodyPaint(width: 4.4));
    _glow(c, const Offset(50, 47), accent, r: 9);
    // Wide V-arms to bar
    c.drawLine(const Offset(46, 42), const Offset(34, 30), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(34, 30), const Offset(36, 16), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(54, 42), const Offset(66, 30), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(66, 30), const Offset(64, 16), _bodyPaint(width: 4.2));
    _arrow(c, const Offset(68, 58), const Offset(68, 38), accent);
  }

  void _drawLatPulldown(Canvas c, Color accent) {
    // Overhead pulley + bar
    c.drawLine(const Offset(50, 12), const Offset(50, 26), _equipPaint(width: 2.2));
    c.drawLine(const Offset(28, 26), const Offset(72, 26), _accentPaint(width: 3.4));
    // Seat
    c.drawLine(const Offset(36, 72), const Offset(64, 72), _equipPaint(width: 3.8));
    c.drawLine(const Offset(50, 72), const Offset(50, 88), _equipPaint(width: 3.0));
    // Athlete seated
    _head(c, const Offset(50, 39));
    c.drawLine(const Offset(50, 47), const Offset(50, 70), _bodyPaint(width: 6.2));
    _glow(c, const Offset(50, 54), accent, r: 8.5);
    c.drawLine(const Offset(46, 48), const Offset(32, 26), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(54, 48), const Offset(68, 26), _bodyPaint(width: 4.2));
    _arrow(c, const Offset(78, 24), const Offset(78, 46), accent);
  }

  void _drawBarbellRow(Canvas c, Color accent) {
    // Hinged torso ~45 deg
    _head(c, const Offset(66, 30));
    c.drawLine(const Offset(60, 37), const Offset(36, 54), _bodyPaint(width: 6.4)); // back
    c.drawLine(const Offset(36, 54), const Offset(42, 70), _bodyPaint(width: 5.0)); // thigh
    c.drawLine(const Offset(42, 70), const Offset(38, 86), _bodyPaint(width: 4.8)); // shin
    _glow(c, const Offset(50, 44), accent, r: 9);
    // Arms pulling barbell up to waist
    c.drawLine(const Offset(54, 42), const Offset(56, 66), _bodyPaint(width: 4.4));
    _plate(c, const Offset(56, 72), accent, r: 8);
    _arrow(c, const Offset(72, 74), const Offset(72, 52), accent);
  }

  void _drawSeatedRow(Canvas c, Color accent) {
    // Cable tower on right
    c.drawLine(const Offset(84, 24), const Offset(84, 88), _equipPaint(width: 3.6));
    c.drawLine(const Offset(20, 74), const Offset(56, 74), _equipPaint(width: 4.0));
    // Athlete seated upright
    _head(c, const Offset(32, 34));
    c.drawLine(const Offset(32, 42), const Offset(32, 70), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(32, 70), const Offset(58, 72), _bodyPaint(width: 4.8));
    c.drawLine(const Offset(58, 72), const Offset(72, 82), _bodyPaint(width: 4.6));
    _glow(c, const Offset(30, 52), accent, r: 8.5);
    // Arm pulling cable horizontally
    c.drawLine(const Offset(34, 48), const Offset(56, 56), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(56, 56), const Offset(84, 56), _accentPaint(width: 2.2));
    _arrow(c, const Offset(74, 44), const Offset(52, 44), accent);
  }

  void _drawDbRow(Canvas c, Color accent) {
    _flatBench(c, 66);
    // Torso horizontal supported by hand & knee on bench
    _head(c, const Offset(66, 38));
    c.drawLine(const Offset(58, 44), const Offset(34, 48), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(56, 46), const Offset(58, 66), _bodyPaint(width: 4.0)); // support arm
    c.drawLine(const Offset(34, 48), const Offset(34, 66), _bodyPaint(width: 4.6)); // knee on bench
    c.drawLine(const Offset(34, 48), const Offset(22, 86), _bodyPaint(width: 4.6)); // planted leg
    _glow(c, const Offset(46, 46), accent, r: 8);
    // Rowing arm with dumbbell
    c.drawLine(const Offset(52, 46), const Offset(50, 68), _bodyPaint(width: 4.4));
    _dumbbell(c, const Offset(50, 72), accent);
    _arrow(c, const Offset(76, 72), const Offset(76, 50), accent);
  }

  void _drawDeadlift(Canvas c, Color accent, {required bool isRdl}) {
    final hipY = isRdl ? 50.0 : 58.0;
    final barY = isRdl ? 68.0 : 79.0;
    _head(c, Offset(62, isRdl ? 30 : 34));
    c.drawLine(Offset(56, isRdl ? 37 : 41), Offset(34, hipY), _bodyPaint(width: 6.4));
    c.drawLine(Offset(34, hipY), Offset(44, isRdl ? 68 : 72), _bodyPaint(width: 5.2));
    c.drawLine(Offset(44, isRdl ? 68 : 72), const Offset(42, 86), _bodyPaint(width: 4.8));
    _glow(c, Offset(isRdl ? 39 : 45, isRdl ? 60 : 48), accent, r: 9);
    c.drawLine(Offset(52, isRdl ? 41 : 45), Offset(54, barY), _bodyPaint(width: 4.4));
    _plate(c, Offset(54, barY), accent, r: 8.5);
    _arrow(c, const Offset(74, 74), const Offset(74, 44), accent);
  }

  // ---- PIERNAS ----
  void _drawSquat(Canvas c, Color accent) {
    // Squatting side-profile
    _head(c, const Offset(52, 24));
    // Barbell on shoulders
    _plate(c, const Offset(48, 34), accent, r: 7.5);
    c.drawLine(const Offset(49, 33), const Offset(36, 58), _bodyPaint(width: 6.4)); // torso
    c.drawLine(const Offset(36, 58), const Offset(58, 62), _bodyPaint(width: 5.4)); // thigh
    c.drawLine(const Offset(58, 62), const Offset(50, 86), _bodyPaint(width: 5.0)); // shin
    _glow(c, const Offset(48, 60), accent, r: 9);
    _arrow(c, const Offset(74, 34), const Offset(74, 62), accent);
  }

  void _drawLegPress(Canvas c, Color accent) {
    // 45° sled track + seat
    c.drawLine(const Offset(24, 52), const Offset(42, 74), _equipPaint(width: 4.2));
    c.drawLine(const Offset(66, 26), const Offset(82, 46), _accentPaint(width: 4.6)); // footplate
    // Reclined athlete pushing sled
    _head(c, const Offset(24, 46));
    c.drawLine(const Offset(29, 52), const Offset(44, 70), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(44, 70), const Offset(52, 50), _bodyPaint(width: 5.2));
    c.drawLine(const Offset(52, 50), const Offset(72, 36), _bodyPaint(width: 5.0));
    _glow(c, const Offset(50, 56), accent, r: 8.5);
    _arrow(c, const Offset(56, 30), const Offset(74, 18), accent);
  }

  void _drawLegExtension(Canvas c, Color accent) {
    // Machine seat
    c.drawLine(const Offset(30, 34), const Offset(30, 62), _equipPaint(width: 4.0));
    c.drawLine(const Offset(30, 62), const Offset(54, 62), _equipPaint(width: 4.0));
    c.drawLine(const Offset(42, 62), const Offset(42, 88), _equipPaint(width: 3.0));
    // Seated athlete extending leg straight forward
    _head(c, const Offset(38, 28));
    c.drawLine(const Offset(38, 36), const Offset(38, 60), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(38, 60), const Offset(58, 60), _bodyPaint(width: 5.2));
    c.drawLine(const Offset(58, 60), const Offset(76, 54), _bodyPaint(width: 4.8));
    _plate(c, const Offset(76, 54), accent, r: 4.5);
    _glow(c, const Offset(50, 59), accent, r: 8);
    _arrow(c, const Offset(68, 76), const Offset(78, 62), accent);
  }

  void _drawLegCurl(Canvas c, Color accent) {
    // Prone bench
    _flatBench(c, 60);
    _head(c, const Offset(24, 51));
    c.drawLine(const Offset(32, 54), const Offset(62, 54), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(62, 54), const Offset(74, 54), _bodyPaint(width: 5.0));
    c.drawLine(const Offset(74, 54), const Offset(64, 34), _bodyPaint(width: 4.8));
    _plate(c, const Offset(64, 34), accent, r: 4.5);
    _glow(c, const Offset(68, 52), accent, r: 8);
    _arrow(c, const Offset(82, 48), const Offset(72, 30), accent);
  }

  void _drawBulgarian(Canvas c, Color accent) {
    // Rear bench
    c.drawLine(const Offset(16, 66), const Offset(34, 66), _equipPaint(width: 4.0));
    c.drawLine(const Offset(25, 66), const Offset(25, 88), _equipPaint(width: 3.0));
    // Split squat athlete
    _head(c, const Offset(52, 22));
    c.drawLine(const Offset(52, 30), const Offset(50, 56), _bodyPaint(width: 6.0));
    // Front leg bent 90 deg
    c.drawLine(const Offset(50, 56), const Offset(70, 62), _bodyPaint(width: 5.2));
    c.drawLine(const Offset(70, 62), const Offset(68, 86), _bodyPaint(width: 4.8));
    // Back leg on bench
    c.drawLine(const Offset(50, 56), const Offset(42, 74), _bodyPaint(width: 4.8));
    c.drawLine(const Offset(42, 74), const Offset(26, 64), _bodyPaint(width: 4.4));
    _glow(c, const Offset(62, 60), accent, r: 8.5);
    _dumbbell(c, const Offset(54, 64), accent);
    _arrow(c, const Offset(78, 38), const Offset(78, 60), accent);
  }

  void _drawHipThrust(Canvas c, Color accent) {
    // Bench behind upper back
    c.drawLine(const Offset(16, 56), const Offset(34, 56), _equipPaint(width: 4.2));
    c.drawLine(const Offset(24, 56), const Offset(24, 88), _equipPaint(width: 3.2));
    // Bridge posture
    _head(c, const Offset(26, 44));
    c.drawLine(const Offset(33, 52), const Offset(58, 52), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(58, 52), const Offset(76, 56), _bodyPaint(width: 5.2));
    c.drawLine(const Offset(76, 56), const Offset(76, 86), _bodyPaint(width: 4.8));
    _plate(c, const Offset(56, 48), accent, r: 7.0);
    _glow(c, const Offset(56, 54), accent, r: 8.5);
    _arrow(c, const Offset(56, 76), const Offset(56, 60), accent);
  }

  void _drawCalfRaise(Canvas c, Color accent) {
    // Step block
    c.drawRect(
      const Rect.fromLTWH(38, 80, 24, 8),
      Paint()..color = const Color(0xFF475569),
    );
    _head(c, const Offset(50, 20));
    c.drawLine(const Offset(50, 28), const Offset(50, 54), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(50, 54), const Offset(50, 78), _bodyPaint(width: 5.2));
    _glow(c, const Offset(50, 72), accent, r: 8);
    _arrow(c, const Offset(72, 72), const Offset(72, 48), accent);
  }

  // ---- HOMBROS ----
  void _drawOverheadPress(Canvas c, Color accent, {required bool seated}) {
    if (seated) {
      c.drawLine(const Offset(38, 46), const Offset(38, 72), _equipPaint(width: 3.8));
      c.drawLine(const Offset(38, 72), const Offset(62, 72), _equipPaint(width: 3.8));
    }
    _head(c, const Offset(50, 34));
    c.drawLine(const Offset(50, 42), const Offset(50, 68), _bodyPaint(width: 6.2));
    if (!seated) {
      c.drawLine(const Offset(50, 68), const Offset(44, 86), _bodyPaint(width: 4.6));
      c.drawLine(const Offset(50, 68), const Offset(56, 86), _bodyPaint(width: 4.6));
    }
    _glow(c, const Offset(44, 44), accent, r: 6.5);
    _glow(c, const Offset(56, 44), accent, r: 6.5);
    // Arms pressing overhead
    c.drawLine(const Offset(45, 44), const Offset(34, 24), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(55, 44), const Offset(66, 24), _bodyPaint(width: 4.2));
    if (seated) {
      _dumbbell(c, const Offset(34, 20), accent);
      _dumbbell(c, const Offset(66, 20), accent);
    } else {
      _barbell(c, const Offset(26, 20), const Offset(74, 20), accent);
    }
    _arrow(c, const Offset(82, 46), const Offset(82, 22), accent);
  }

  void _drawLateralRaise(Canvas c, Color accent) {
    _head(c, const Offset(50, 26));
    c.drawLine(const Offset(50, 34), const Offset(50, 62), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(50, 62), const Offset(43, 86), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(50, 62), const Offset(57, 86), _bodyPaint(width: 4.6));
    _glow(c, const Offset(42, 38), accent, r: 6.5);
    _glow(c, const Offset(58, 38), accent, r: 6.5);
    // T-pose arms raising dumbbells laterally
    c.drawLine(const Offset(44, 38), const Offset(20, 42), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(56, 38), const Offset(80, 42), _bodyPaint(width: 4.2));
    _dumbbell(c, const Offset(18, 42), accent, vertical: true);
    _dumbbell(c, const Offset(82, 42), accent, vertical: true);
    _arrow(c, const Offset(20, 60), const Offset(20, 48), accent);
    _arrow(c, const Offset(80, 60), const Offset(80, 48), accent);
  }

  void _drawFacePull(Canvas c, Color accent) {
    // High cable tower on right
    c.drawLine(const Offset(84, 16), const Offset(84, 88), _equipPaint(width: 3.6));
    _head(c, const Offset(34, 28));
    c.drawLine(const Offset(34, 36), const Offset(36, 62), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(36, 62), const Offset(30, 86), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(36, 62), const Offset(44, 86), _bodyPaint(width: 4.6));
    _glow(c, const Offset(36, 38), accent, r: 8);
    // Pulling rope toward face
    c.drawLine(const Offset(38, 38), const Offset(54, 32), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(54, 32), const Offset(84, 32), _accentPaint(width: 2.2));
    _arrow(c, const Offset(72, 22), const Offset(50, 22), accent);
  }

  void _drawRearDelt(Canvas c, Color accent) {
    // Bent-over / machine rear fly
    _head(c, const Offset(50, 32));
    c.drawLine(const Offset(50, 40), const Offset(50, 64), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(50, 64), const Offset(44, 86), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(50, 64), const Offset(56, 86), _bodyPaint(width: 4.6));
    _glow(c, const Offset(43, 42), accent, r: 6.5);
    _glow(c, const Offset(57, 42), accent, r: 6.5);
    c.drawLine(const Offset(44, 42), const Offset(22, 36), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(56, 42), const Offset(78, 36), _bodyPaint(width: 4.2));
    _arrow(c, const Offset(34, 52), const Offset(20, 42), accent);
    _arrow(c, const Offset(66, 52), const Offset(80, 42), accent);
  }

  // ---- BÍCEPS ----
  void _drawBicepCurl(Canvas c, Color accent, {required int style}) {
    _head(c, const Offset(46, 22));
    c.drawLine(const Offset(46, 30), const Offset(46, 60), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(46, 60), const Offset(42, 86), _bodyPaint(width: 4.8));
    c.drawLine(const Offset(46, 60), const Offset(50, 86), _bodyPaint(width: 4.8));
    // Upper arm fixed + forearm curled up
    c.drawLine(const Offset(48, 36), const Offset(50, 52), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(50, 52), const Offset(66, 42), _bodyPaint(width: 4.6));
    _glow(c, const Offset(51, 45), accent, r: 7.5);
    if (style == 0) {
      _plate(c, const Offset(68, 40), accent, r: 6.0);
    } else {
      _dumbbell(c, const Offset(68, 40), accent, vertical: true);
    }
    _arrow(c, const Offset(68, 62), const Offset(74, 46), accent);
  }

  void _drawInclineCurl(Canvas c, Color accent) {
    c.drawLine(const Offset(26, 36), const Offset(52, 68), _equipPaint(width: 4.0));
    c.drawLine(const Offset(52, 68), const Offset(70, 68), _equipPaint(width: 4.0));
    _head(c, const Offset(34, 28));
    c.drawLine(const Offset(39, 36), const Offset(54, 62), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(54, 62), const Offset(72, 70), _bodyPaint());
    c.drawLine(const Offset(72, 70), const Offset(74, 86), _bodyPaint());
    // Arm hanging behind torso curling up
    c.drawLine(const Offset(42, 42), const Offset(38, 62), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(38, 62), const Offset(52, 56), _bodyPaint(width: 4.4));
    _glow(c, const Offset(41, 54), accent, r: 7.5);
    _dumbbell(c, const Offset(54, 55), accent);
    _arrow(c, const Offset(46, 76), const Offset(56, 62), accent);
  }

  // ---- TRÍCEPS ----
  void _drawTricepPushdown(Canvas c, Color accent) {
    // High pulley on right
    c.drawLine(const Offset(80, 14), const Offset(80, 88), _equipPaint(width: 3.4));
    _head(c, const Offset(38, 24));
    c.drawLine(const Offset(38, 32), const Offset(38, 60), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(38, 60), const Offset(34, 86), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(38, 60), const Offset(44, 86), _bodyPaint(width: 4.6));
    // Elbow pinned, pushing cable down
    c.drawLine(const Offset(40, 38), const Offset(44, 52), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(44, 52), const Offset(62, 62), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(62, 62), const Offset(80, 18), _accentPaint(width: 2.0));
    _glow(c, const Offset(42, 45), accent, r: 7.5);
    _arrow(c, const Offset(66, 44), const Offset(66, 66), accent);
  }

  void _drawSkullcrusher(Canvas c, Color accent) {
    _flatBench(c, 68);
    _head(c, const Offset(26, 59));
    c.drawLine(const Offset(34, 62), const Offset(64, 62), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(64, 62), const Offset(76, 70), _bodyPaint());
    c.drawLine(const Offset(76, 70), const Offset(76, 86), _bodyPaint());
    // Upper arm vertical, forearm hinging behind forehead
    c.drawLine(const Offset(40, 60), const Offset(38, 38), _bodyPaint(width: 4.5));
    c.drawLine(const Offset(38, 38), const Offset(22, 42), _bodyPaint(width: 4.4));
    _plate(c, const Offset(20, 42), accent, r: 5.5);
    _glow(c, const Offset(39, 48), accent, r: 7);
    _arrow(c, const Offset(24, 32), const Offset(40, 24), accent);
  }

  void _drawOverheadTri(Canvas c, Color accent) {
    c.drawLine(const Offset(18, 16), const Offset(18, 88), _equipPaint(width: 3.4));
    _head(c, const Offset(54, 28));
    c.drawLine(const Offset(50, 36), const Offset(46, 62), _bodyPaint(width: 6.0));
    c.drawLine(const Offset(46, 62), const Offset(40, 86), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(46, 62), const Offset(56, 86), _bodyPaint(width: 4.6));
    // Elbow high extending forward
    c.drawLine(const Offset(50, 38), const Offset(46, 20), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(46, 20), const Offset(68, 22), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(18, 30), const Offset(46, 20), _accentPaint(width: 2.0));
    _glow(c, const Offset(48, 28), accent, r: 7.5);
    _arrow(c, const Offset(56, 12), const Offset(76, 16), accent);
  }

  // ---- CORE ----
  void _drawPlank(Canvas c, Color accent) {
    _head(c, const Offset(22, 62));
    c.drawLine(const Offset(29, 66), const Offset(78, 76), _bodyPaint(width: 6.2)); // straight plank line
    c.drawLine(const Offset(30, 66), const Offset(30, 84), _bodyPaint(width: 4.4)); // upper arm
    c.drawLine(const Offset(30, 84), const Offset(20, 86), _bodyPaint(width: 4.2)); // forearm
    c.drawLine(const Offset(78, 76), const Offset(82, 86), _bodyPaint(width: 4.2)); // toes
    _glow(c, const Offset(52, 70), accent, r: 9.5);
  }

  void _drawCableCrunch(Canvas c, Color accent) {
    c.drawLine(const Offset(80, 14), const Offset(80, 88), _equipPaint(width: 3.4));
    // Kneeling crunching down
    _head(c, const Offset(48, 48));
    c.drawLine(const Offset(44, 56), const Offset(34, 72), _bodyPaint(width: 6.2));
    c.drawLine(const Offset(34, 72), const Offset(36, 86), _bodyPaint(width: 4.8));
    c.drawLine(const Offset(36, 86), const Offset(22, 86), _bodyPaint(width: 4.4));
    c.drawLine(const Offset(54, 46), const Offset(80, 18), _accentPaint(width: 2.0));
    _glow(c, const Offset(42, 64), accent, r: 8.5);
    _arrow(c, const Offset(58, 56), const Offset(52, 74), accent);
  }

  void _drawHangingLegRaise(Canvas c, Color accent) {
    c.drawLine(const Offset(22, 14), const Offset(78, 14), _equipPaint(width: 4.0));
    _head(c, const Offset(42, 34));
    c.drawLine(const Offset(42, 14), const Offset(42, 30), _bodyPaint(width: 4.2));
    c.drawLine(const Offset(42, 40), const Offset(42, 64), _bodyPaint(width: 6.0));
    // Legs raised L-shape
    c.drawLine(const Offset(42, 64), const Offset(70, 56), _bodyPaint(width: 5.0));
    _glow(c, const Offset(44, 58), accent, r: 8.5);
    _arrow(c, const Offset(66, 78), const Offset(72, 62), accent);
  }

  // ---- CARDIO ----
  void _drawTreadmill(Canvas c, Color accent) {
    // Inclined belt + console
    c.drawLine(const Offset(18, 84), const Offset(76, 68), _equipPaint(width: 4.8));
    c.drawLine(const Offset(74, 68), const Offset(78, 34), _equipPaint(width: 3.4));
    c.drawLine(const Offset(70, 34), const Offset(82, 34), _accentPaint(width: 3.6));
    // Walking athlete uphill
    _head(c, const Offset(46, 26));
    c.drawLine(const Offset(46, 34), const Offset(44, 56), _bodyPaint(width: 5.8));
    c.drawLine(const Offset(44, 56), const Offset(56, 70), _bodyPaint(width: 4.6));
    c.drawLine(const Offset(44, 56), const Offset(32, 76), _bodyPaint(width: 4.6));
    _glow(c, const Offset(46, 46), accent, r: 8);
    _arrow(c, const Offset(28, 42), const Offset(54, 34), accent);
  }

  void _drawFallbackForGroup(Canvas c, Color accent) {
    switch (muscleGroup) {
      case MuscleGroup.pecho:
        _drawBenchBar(c, accent);
      case MuscleGroup.espalda:
        _drawBarbellRow(c, accent);
      case MuscleGroup.piernas:
        _drawSquat(c, accent);
      case MuscleGroup.hombros:
        _drawOverheadPress(c, accent, seated: false);
      case MuscleGroup.biceps:
        _drawBicepCurl(c, accent, style: 1);
      case MuscleGroup.triceps:
        _drawTricepPushdown(c, accent);
      case MuscleGroup.core:
        _drawPlank(c, accent);
      case MuscleGroup.cardio:
        _drawTreadmill(c, accent);
      case MuscleGroup.otro:
        _drawSquat(c, accent);
    }
  }

  @override
  bool shouldRepaint(covariant _ExerciseDiagramPainter oldDelegate) {
    return oldDelegate.exerciseId != exerciseId ||
        oldDelegate.muscleGroup != muscleGroup;
  }
}
