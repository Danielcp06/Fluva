import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../models/cycle_models.dart';
import '../services/cycle_calculator.dart';
import '../widgets/ad_banner_placeholder.dart';
import '../widgets/charts_widgets.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final snapshot = controller.snapshot;
    final history = snapshot.history;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              // Tarjetas resumen de medias calculadas automáticamente
              Row(
                children: [
                  Expanded(
                    child: _StatKpiCard(
                      label: 'Ciclo medio',
                      value: '${snapshot.effectiveCycleLength} d',
                      accent: palette.periodColor,
                      softBg: palette.periodSoft,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatKpiCard(
                      label: 'Sangrado medio',
                      value: '${snapshot.effectivePeriodLength} d',
                      accent: palette.ovulationColor,
                      softBg: palette.ovulationSoft,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatKpiCard(
                      label: 'Periodos',
                      value: '${history.length}',
                      accent: palette.fertileColor,
                      softBg: palette.fertileSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Gráfico de regularidad del ciclo
              CycleRegularityChart(
                history: history,
                averageCycleLength: snapshot.effectiveCycleLength,
              ),
              const SizedBox(height: 14),

              // Gráfico de síntomas más frecuentes
              SymptomFrequencyChart(
                frequencies: controller.symptomFrequencies,
              ),
              const SizedBox(height: 20),

              // Historial de ciclos pasados
              Text(
                'Historial de ciclos',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (history.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      'Todavía no hay periodos registrados. Cuando añadas días de regla verás aquí el historial completo con fechas y duraciones.',
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                    ),
                  ),
                )
              else
                ...history.map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _CycleHistoryTile(record: record),
                  ),
                ),
            ],
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }
}

class _StatKpiCard extends StatelessWidget {
  const _StatKpiCard({
    required this.label,
    required this.value,
    required this.accent,
    required this.softBg,
  });

  final String label;
  final String value;
  final Color accent;
  final Color softBg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: softBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleHistoryTile extends StatelessWidget {
  const _CycleHistoryTile({required this.record});

  final CycleRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final isCurrent = record.cycleLengthDays == null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isCurrent ? palette.periodSoft : palette.follicularSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.calendar_month_rounded,
                size: 20,
                color: isCurrent
                    ? palette.periodColor
                    : palette.follicularColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Inicio: ${DateUtilsEs.formatShort(record.startDate)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Sangrado: ${record.periodDurationDays} ${record.periodDurationDays == 1 ? 'día' : 'días'} (hasta ${DateUtilsEs.formatDayMonth(record.periodEndDate)})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isCurrent ? palette.periodSoft : palette.ovulationSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isCurrent ? 'En curso' : '${record.cycleLengthDays} días',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isCurrent
                      ? palette.periodColor
                      : palette.ovulationColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
