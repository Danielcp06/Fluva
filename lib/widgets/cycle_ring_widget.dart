import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../services/cycle_calculator.dart';

class CycleRingWidget extends StatelessWidget {
  const CycleRingWidget({
    super.key,
    required this.snapshot,
  });

  final CyclePredictionSnapshot snapshot;

  String _countdownSubtitle() {
    if (!snapshot.hasCycleData) {
      return 'Registra tu último periodo para activar tus predicciones';
    }
    if (snapshot.isPeriodToday) {
      final dayInPeriod = snapshot.currentCycleDay.clamp(1, 14);
      return 'Día $dayInPeriod de tu periodo actual';
    }
    final days = snapshot.daysUntilNextPeriod;
    if (days > 1) {
      return 'Próximo periodo en $days días';
    }
    if (days == 1) {
      return 'Próximo periodo estimado mañana';
    }
    if (days == 0) {
      return 'Periodo estimado para hoy';
    }
    final lateDays = days.abs();
    return lateDays == 1
        ? 'Llevas 1 día de retraso'
        : 'Llevas $lateDays días de retraso';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final phase = snapshot.currentPhase;
    final hasData = snapshot.hasCycleData;
    final accent = hasData ? palette.phaseAccent(phase) : palette.periodColor;
    final softBg = hasData ? palette.phaseBackground(phase) : palette.periodSoft;

    final progress = !snapshot.hasCycleData
        ? 0.08
        : (snapshot.currentCycleDay / snapshot.effectiveCycleLength)
            .clamp(0.05, 1.0);

    final periodFraction =
        (snapshot.effectivePeriodLength / snapshot.effectiveCycleLength)
            .clamp(0.08, 0.35);

    return LayoutBuilder(
      builder: (context, constraints) {
        final ringSize = (constraints.maxWidth * 0.72).clamp(205.0, 248.0);

        return Center(
          child: SizedBox(
            width: ringSize,
            height: ringSize,
            child: CustomPaint(
              painter: _CycleRingPainter(
                progress: progress,
                periodFraction: periodFraction,
                accentColor: accent,
                periodHintColor: palette.periodColor.withValues(alpha: 0.25),
                trackColor: palette.cardBorder.withValues(alpha: 0.65),
                surfaceColor: theme.colorScheme.surface,
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: softBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            hasData ? phase.icon : Icons.spa_outlined,
                            size: 14,
                            color: accent,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              hasData ? phase.title : 'Sin registros aún',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      snapshot.hasCycleData
                          ? 'Día ${snapshot.currentCycleDay}'
                          : 'Bienvenida',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _countdownSubtitle(),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.25,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.72,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CycleRingPainter extends CustomPainter {
  _CycleRingPainter({
    required this.progress,
    required this.periodFraction,
    required this.accentColor,
    required this.periodHintColor,
    required this.trackColor,
    required this.surfaceColor,
  });

  final double progress;
  final double periodFraction;
  final Color accentColor;
  final Color periodHintColor;
  final Color trackColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 15.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Fondo circular interior suave
    final innerFill = Paint()
      ..color = surfaceColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius - strokeWidth * 0.65, innerFill);

    // Pista completa
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    // Marca tenue de referencia para los días menstruales al inicio del anillo
    const startAngle = -math.pi / 2;
    final periodHintPaint = Paint()
      ..color = periodHintColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      startAngle,
      2 * math.pi * periodFraction,
      false,
      periodHintPaint,
    );

    // Arco de progreso actual
    final sweepAngle = 2 * math.pi * progress;
    final progressPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweepAngle, false, progressPaint);

    // Indicador circular en la punta del progreso
    final knobAngle = startAngle + sweepAngle;
    final knobOffset = Offset(
      center.dx + radius * math.cos(knobAngle),
      center.dy + radius * math.sin(knobAngle),
    );
    canvas.drawCircle(
      knobOffset,
      strokeWidth * 0.56,
      Paint()..color = surfaceColor,
    );
    canvas.drawCircle(
      knobOffset,
      strokeWidth * 0.38,
      Paint()..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CycleRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.surfaceColor != surfaceColor;
  }
}
