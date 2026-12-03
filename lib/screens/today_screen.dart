import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../data/recommendations_data.dart';
import '../models/cycle_models.dart';
import '../services/cycle_calculator.dart';
import '../widgets/ad_banner_placeholder.dart';
import '../widgets/cycle_ring_widget.dart';
import '../widgets/day_log_sheet.dart';
import '../widgets/medical_disclaimer_card.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.controller,
    required this.onNavigateToTips,
  });

  final CycleController controller;
  final VoidCallback onNavigateToTips;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final snapshot = controller.snapshot;
    final todayLog = controller.todayLog;
    final tips = controller.todayRecommendations;
    final featuredTip = tips.isNotEmpty ? tips.first : null;
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final isLate = snapshot.hasCycleData &&
        !snapshot.isPeriodToday &&
        snapshot.daysUntilNextPeriod < 0;
    final lateDays = isLate ? snapshot.daysUntilNextPeriod.abs() : 0;
    final showPainDisclaimer =
        !isLate && controller.hasPainOrPersistentSymptoms;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              // Saludo de fecha actual
              Center(
                child: Text(
                  'Hoy, ${DateUtilsEs.formatDayMonth(today)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Anillo visual del ciclo
              CycleRingWidget(snapshot: snapshot),
              const SizedBox(height: 16),

              // Resumen breve de la fase actual o bienvenida inicial vacía
              Text(
                snapshot.hasCycleData
                    ? snapshot.currentPhase.summary
                    : 'Aún no has registrado ninguna regla. Pulsa en "Registrar periodo" cuando comience tu ciclo o anota tus síntomas de hoy.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.4,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.76),
                ),
              ),
              const SizedBox(height: 18),

              // Botones rápidos principales
              Row(
                children: [
                  Expanded(
                    child: snapshot.isPeriodToday
                        ? OutlinedButton.icon(
                            onPressed: controller.toggleQuickPeriodToday,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.periodColor,
                              side: BorderSide(color: palette.periodColor),
                            ),
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 19,
                            ),
                            label: const Text(
                              'Terminar periodo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        : FilledButton.icon(
                            onPressed: controller.toggleQuickPeriodToday,
                            icon: const Icon(
                              Icons.water_drop_rounded,
                              size: 19,
                            ),
                            label: const Text(
                              'Registrar periodo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () => DayLogSheet.show(
                      context: context,
                      date: today,
                      controller: controller,
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 20),
                    label: const Text('Síntomas'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Tarjeta empática de retraso menstrual (sin alarmismo)
              if (isLate) ...[
                _LatePeriodInfoCard(lateDays: lateDays),
                const SizedBox(height: 14),
              ],

              // Mensaje amigable cuando todavía no hay ninguna regla registrada
              if (!snapshot.hasCycleData) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: palette.periodSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.spa_outlined,
                            color: palette.periodColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tu seguimiento empieza contigo',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'No hay datos previos cargados. En cuanto registres tu primer día de regla o tus síntomas, tus predicciones y calendario se irán adaptando automáticamente.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  height: 1.4,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.74,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Tarjeta destacada: Recomendación del día
              if (featuredTip != null)
                _FeaturedRecommendationCard(
                  tip: featuredTip,
                  extraCount: tips.length > 1 ? tips.length - 1 : 0,
                  onTapMore: onNavigateToTips,
                ),
              const SizedBox(height: 14),

              // Próximas fechas estimadas (Ventana fértil y Ovulación)
              if (snapshot.hasCycleData &&
                  snapshot.nextFertileStart != null &&
                  snapshot.nextOvulationDate != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: _MiniInfoCard(
                        icon: Icons.favorite_border_rounded,
                        accent: palette.fertileColor,
                        softBg: palette.fertileSoft,
                        label: 'Ventana fértil',
                        value:
                            '${snapshot.nextFertileStart!.day} - ${DateUtilsEs.formatDayMonth(snapshot.nextFertileEnd!)}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniInfoCard(
                        icon: Icons.auto_awesome_rounded,
                        accent: palette.ovulationColor,
                        softBg: palette.ovulationSoft,
                        label: 'Ovulación est.',
                        value: DateUtilsEs.formatDayMonth(
                          snapshot.nextOvulationDate!,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],

              // Estado y síntomas registrados hoy
              _TodayStatusCard(
                todayLog: todayLog,
                onEdit: () => DayLogSheet.show(
                  context: context,
                  date: today,
                  controller: controller,
                ),
              ),
              if (showPainDisclaimer) ...[
                const SizedBox(height: 14),
                const MedicalDisclaimerCard(compact: true),
              ],
            ],
          ),
        ),
        const AdBannerPlaceholder(),
      ],
    );
  }
}

class _LatePeriodInfoCard extends StatelessWidget {
  const _LatePeriodInfoCard({required this.lateDays});

  final int lateDays;

  static const List<String> _commonCauses = [
    'Estrés físico o emocional en los últimos días.',
    'Cambios recientes en la rutina, viajes o falta de sueño.',
    'Cambios en la alimentación, peso o ejercicio intenso.',
    'Desajustes hormonales temporales o ciclos naturalmente irregulares.',
    'Posibilidad de embarazo (si has mantenido relaciones sin protección, puedes hacerte una prueba si lo deseas).',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.lutealSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.lutealColor.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.schedule_rounded,
                  size: 20,
                  color: palette.lutealColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  lateDays == 1
                      ? 'Llevas 1 día de retraso'
                      : 'Llevas $lateDays días de retraso',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Un retraso puntual es muy común y no suele ser motivo de alarma. Algunas causas cotidianas frecuentes son:',
            style: theme.textTheme.bodySmall?.copyWith(
              height: 1.4,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 10),
          ..._commonCauses.map(
            (cause) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•  ',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.lutealColor,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      cause,
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const MedicalDisclaimerCard(compact: true),
        ],
      ),
    );
  }
}

class _FeaturedRecommendationCard extends StatelessWidget {
  const _FeaturedRecommendationCard({
    required this.tip,
    required this.extraCount,
    required this.onTapMore,
  });

  final WellnessTip tip;
  final int extraCount;
  final VoidCallback onTapMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            palette.periodSoft,
            palette.ovulationSoft.withValues(alpha: 0.75),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  tip.icon,
                  size: 20,
                  color: palette.periodColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recomendación del día',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.periodColor,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Text(
                      tip.tag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.65,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            tip.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tip.body,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          if (extraCount > 0) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onTapMore,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.menu_book_rounded, size: 16),
                label: Text('Ver $extraCount consejos más'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniInfoCard extends StatelessWidget {
  const _MiniInfoCard({
    required this.icon,
    required this.accent,
    required this.softBg,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color accent;
  final Color softBg;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: softBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.65,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayStatusCard extends StatelessWidget {
  const _TodayStatusCard({
    required this.todayLog,
    required this.onEdit,
  });

  final DailyLog? todayLog;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final hasLog = todayLog != null && !todayLog!.isEmpty;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasLog ? 'Tu registro de hoy' : '¿Cómo te sientes hoy?',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    hasLog ? Icons.edit_outlined : Icons.add_circle_outline,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!hasLog)
                Text(
                  'Pulsa aquí para anotar tu flujo, estado de ánimo, síntomas físicos o notas personales.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.35,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                  ),
                )
              else ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (todayLog!.isPeriod)
                      _TagChip(
                        icon: Icons.water_drop_rounded,
                        label: todayLog!.flow != null
                            ? 'Flujo ${todayLog!.flow!.label.toLowerCase()}'
                            : 'Periodo',
                        color: palette.periodColor,
                        bg: palette.periodSoft,
                      ),
                    if (todayLog!.mood != null)
                      _TagChip(
                        icon: todayLog!.mood!.icon,
                        label: todayLog!.mood!.label,
                        color: palette.ovulationColor,
                        bg: palette.ovulationSoft,
                      ),
                    ...todayLog!.symptoms.map(
                      (s) => _TagChip(
                        icon: s.icon,
                        label: s.label,
                        color: palette.fertileColor,
                        bg: palette.fertileSoft,
                      ),
                    ),
                  ],
                ),
                if (todayLog!.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '“${todayLog!.notes.trim()}”',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
