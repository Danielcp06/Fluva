import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../models/cycle_models.dart';
import '../services/cycle_calculator.dart';

/// Gráfico limpio de barras comparando la duración de los últimos ciclos
/// completos frente a la media calculada.
class CycleRegularityChart extends StatelessWidget {
  const CycleRegularityChart({
    super.key,
    required this.history,
    required this.averageCycleLength,
  });

  final List<CycleRecord> history;
  final int averageCycleLength;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    final completed = history
        .where((r) => r.cycleLengthDays != null && r.cycleLengthDays! > 0)
        .take(6)
        .toList()
        .reversed
        .toList();

    if (completed.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.follicularSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: palette.follicularColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Regularidad del ciclo en preparación',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cuando registres al menos dos periodos distintos verás aquí la comparativa visual de duración mes a mes.',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final maxDays = math.max(
      40,
      completed.map((c) => c.cycleLengthDays!).reduce(math.max) + 4,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Regularidad de tus ciclos',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.periodSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Media: $averageCycleLength d',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.periodColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Duración total en días entre un periodo y el siguiente',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 155,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: completed.map((record) {
                  final len = record.cycleLengthDays!;
                  final ratio = (len / maxDays).clamp(0.18, 1.0);
                  final isIrregular = (len - averageCycleLength).abs() > 5;
                  final barColor = isIrregular
                      ? palette.lutealColor
                      : palette.periodColor;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${len}d',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Flexible(
                            child: FractionallySizedBox(
                              heightFactor: ratio,
                              child: Container(
                                width: 26,
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DateUtilsEs.monthShort[record.startDate.month - 1],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gráfico horizontal de los síntomas más frecuentes registrados por la usuaria.
class SymptomFrequencyChart extends StatelessWidget {
  const SymptomFrequencyChart({
    super.key,
    required this.frequencies,
  });

  final Map<SymptomType, int> frequencies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    if (frequencies.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.ovulationSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.insights_rounded,
                  color: palette.ovulationColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aún no hay síntomas registrados',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Anota cómo te sientes desde "Hoy" o el Calendario para descubrir qué síntomas se repiten más en tu ciclo.',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final topEntries = frequencies.entries.take(5).toList();
    final maxCount = topEntries.first.value;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Síntomas más frecuentes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Basado en todos tus registros diarios guardados en el dispositivo',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 16),
            ...topEntries.map((entry) {
              final symptom = entry.key;
              final count = entry.value;
              final ratio = (count / maxCount).clamp(0.12, 1.0);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          symptom.icon,
                          size: 17,
                          color: palette.ovulationColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            symptom.label,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          count == 1 ? '1 día' : '$count días',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.ovulationColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        backgroundColor: palette.ovulationSoft,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.ovulationColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
