import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../models/cycle_models.dart';
import '../services/cycle_calculator.dart';
import '../widgets/ad_banner_placeholder.dart';
import '../widgets/day_log_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDate = DateUtilsEs.dateOnly(DateTime.now());

  List<DateTime?> _buildMonthCells(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Lunes = 0 ... Domingo = 6

    final cells = <DateTime?>[
      for (int i = 0; i < leadingBlanks; i++) null,
      for (int day = 1; day <= daysInMonth; day++)
        DateTime(month.year, month.month, day),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  String _kindDescription(CalendarDayKind kind) {
    switch (kind) {
      case CalendarDayKind.loggedPeriod:
        return 'Día de periodo registrado';
      case CalendarDayKind.predictedPeriod:
        return 'Predicción de próximo periodo';
      case CalendarDayKind.fertileWindow:
        return 'Ventana fértil estimada';
      case CalendarDayKind.ovulationDay:
        return 'Día estimado de ovulación';
      case CalendarDayKind.none:
        return 'Sin evento estimado';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final month = widget.controller.focusedMonth;
    final snapshot = widget.controller.snapshot;
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final cells = _buildMonthCells(month);
    final isCurrentMonth =
        month.year == today.year && month.month == today.month;

    final selectedLog = widget.controller.logForDate(_selectedDate);
    final selectedKind = snapshot.dayKindFor(_selectedDate);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // Cabecera de mes
              Row(
                children: [
                  IconButton(
                    tooltip: 'Mes anterior',
                    onPressed: () => widget.controller.changeFocusedMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        DateUtilsEs.formatMonthYear(month),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (!isCurrentMonth)
                    TextButton(
                      onPressed: () {
                        widget.controller.jumpToCurrentMonth();
                        setState(() => _selectedDate = today);
                      },
                      child: const Text('Hoy'),
                    ),
                  IconButton(
                    tooltip: 'Mes siguiente',
                    onPressed: () => widget.controller.changeFocusedMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Leyenda de código de colores
              Wrap(
                spacing: 12,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _LegendDot(
                    color: palette.periodColor,
                    filled: true,
                    label: 'Regla',
                  ),
                  _LegendDot(
                    color: palette.predictedPeriodColor,
                    filled: false,
                    label: 'Predicción',
                  ),
                  _LegendDot(
                    color: palette.fertileColor,
                    filled: true,
                    label: 'Ventana fértil',
                  ),
                  _LegendDot(
                    color: palette.ovulationColor,
                    filled: true,
                    label: 'Ovulación',
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Mensaje amigable cuando aún no existe ningún registro en el calendario
              if (!snapshot.hasCycleData && widget.controller.logs.isEmpty) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.touch_app_outlined,
                          size: 20,
                          color: palette.periodColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tu calendario está vacío. Pulsa cualquier día para registrar tu primer periodo, intensidad de flujo, estado de ánimo o síntomas.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Cuadrícula mensual
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
                  child: Column(
                    children: [
                      Row(
                        children: DateUtilsEs.weekdayShort
                            .map(
                              (w) => Expanded(
                                child: Center(
                                  child: Text(
                                    w,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cells.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 6,
                          crossAxisSpacing: 4,
                          childAspectRatio: 0.95,
                        ),
                        itemBuilder: (context, index) {
                          final date = cells[index];
                          if (date == null) return const SizedBox.shrink();

                          final kind = snapshot.dayKindFor(date);
                          final log = widget.controller.logForDate(date);
                          final hasNotesOrSymptoms = log != null &&
                              (log.symptoms.isNotEmpty ||
                                  log.mood != null ||
                                  log.notes.trim().isNotEmpty);
                          final isToday = date == today;
                          final isSelected = date == _selectedDate;

                          return _CalendarDayTile(
                            date: date,
                            kind: kind,
                            isToday: isToday,
                            isSelected: isSelected,
                            hasExtraLog: hasNotesOrSymptoms,
                            onTap: () {
                              setState(() => _selectedDate = date);
                              DayLogSheet.show(
                                context: context,
                                date: date,
                                controller: widget.controller,
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Resumen del día seleccionado
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${DateUtilsEs.formatDayMonth(_selectedDate)} de ${_selectedDate.year}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _kindDescription(selectedKind),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.68),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => DayLogSheet.show(
                              context: context,
                              date: _selectedDate,
                              controller: widget.controller,
                            ),
                            icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                            label: const Text('Editar'),
                          ),
                        ],
                      ),
                      if (selectedLog != null && !selectedLog.isEmpty) ...[
                        const Divider(height: 22),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (selectedLog.isPeriod)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  Icons.water_drop_rounded,
                                  size: 15,
                                  color: palette.periodColor,
                                ),
                                label: Text(
                                  selectedLog.flow != null
                                      ? 'Sangrado ${selectedLog.flow!.label.toLowerCase()}'
                                      : 'Periodo',
                                ),
                              ),
                            if (selectedLog.mood != null)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  selectedLog.mood!.icon,
                                  size: 15,
                                  color: palette.ovulationColor,
                                ),
                                label: Text(selectedLog.mood!.label),
                              ),
                            ...selectedLog.symptoms.map(
                              (s) => Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(
                                  s.icon,
                                  size: 15,
                                  color: palette.fertileColor,
                                ),
                                label: Text(s.label),
                              ),
                            ),
                          ],
                        ),
                        if (selectedLog.notes.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            selectedLog.notes.trim(),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ],
                  ),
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.filled,
    required this.label,
  });

  final Color color;
  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: filled ? color : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CalendarDayTile extends StatelessWidget {
  const _CalendarDayTile({
    required this.date,
    required this.kind,
    required this.isToday,
    required this.isSelected,
    required this.hasExtraLog,
    required this.onTap,
  });

  final DateTime date;
  final CalendarDayKind kind;
  final bool isToday;
  final bool isSelected;
  final bool hasExtraLog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    Color bg = Colors.transparent;
    Color textColor = theme.colorScheme.onSurface;
    Border? border;

    switch (kind) {
      case CalendarDayKind.loggedPeriod:
        bg = palette.periodColor;
        textColor = Colors.white;
        break;
      case CalendarDayKind.predictedPeriod:
        bg = palette.predictedPeriodSoft;
        textColor = palette.periodColor;
        border = Border.all(color: palette.predictedPeriodColor, width: 1.3);
        break;
      case CalendarDayKind.fertileWindow:
        bg = palette.fertileSoft;
        textColor = palette.fertileColor;
        break;
      case CalendarDayKind.ovulationDay:
        bg = palette.ovulationColor;
        textColor = Colors.white;
        break;
      case CalendarDayKind.none:
        break;
    }

    if (isSelected && border == null) {
      border = Border.all(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
        width: 1.6,
      );
    } else if (isToday && border == null) {
      border = Border.all(color: palette.periodColor, width: 1.4);
    }

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: border,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isToday || kind != CalendarDayKind.none
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            if (hasExtraLog)
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kind == CalendarDayKind.loggedPeriod ||
                          kind == CalendarDayKind.ovulationDay
                      ? Colors.white
                      : theme.colorScheme.primary,
                ),
              )
            else
              const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }
}
