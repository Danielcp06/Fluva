import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../models/cycle_models.dart';
import '../services/cycle_calculator.dart';
import 'medical_disclaimer_card.dart';

class DayLogSheet extends StatefulWidget {
  const DayLogSheet({
    super.key,
    required this.date,
    required this.initialLog,
    required this.onSave,
  });

  final DateTime date;
  final DailyLog? initialLog;
  final Future<void> Function(DailyLog log) onSave;

  static Future<void> show({
    required BuildContext context,
    required DateTime date,
    required CycleController controller,
  }) async {
    final normalized = DateUtilsEs.dateOnly(date);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => DayLogSheet(
        date: normalized,
        initialLog: controller.logForDate(normalized),
        onSave: controller.saveDailyLog,
      ),
    );
  }

  @override
  State<DayLogSheet> createState() => _DayLogSheetState();
}

class _DayLogSheetState extends State<DayLogSheet> {
  late bool _isPeriod;
  FlowIntensity? _flow;
  late Set<SymptomType> _symptoms;
  MoodType? _mood;
  late final TextEditingController _notesController;
  bool _saving = false;

  bool get _isFutureDate {
    final today = DateUtilsEs.dateOnly(DateTime.now());
    return widget.date.isAfter(today);
  }

  @override
  void initState() {
    super.initState();
    final log = widget.initialLog;
    _isPeriod = !_isFutureDate && (log?.isPeriod ?? false);
    _flow = _isFutureDate ? null : log?.flow;
    _symptoms = {...(log?.symptoms ?? const <SymptomType>[])};
    _mood = log?.mood;
    _notesController = TextEditingController(text: log?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_saving) return;
    setState(() => _saving = true);

    final log = DailyLog(
      dateKey: DateUtilsEs.toKey(widget.date),
      isPeriod: !_isFutureDate && _isPeriod,
      flow: !_isFutureDate && _isPeriod ? (_flow ?? FlowIntensity.medium) : null,
      symptoms: _symptoms.toList(),
      mood: _mood,
      notes: _notesController.text.trim(),
    );

    await widget.onSave(log);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _handleClear() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.onSave(DailyLog(dateKey: DateUtilsEs.toKey(widget.date)));
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        builder: (sheetContext, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.cardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Registro diario',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${DateUtilsEs.formatDayMonth(widget.date)} de ${widget.date.year}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    if (_isFutureDate) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: palette.lutealSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: palette.lutealColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Es una fecha futura: puedes dejar notas o recordatorios personales, pero el sangrado solo se registra hasta hoy.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    // 1. Periodo y flujo
                    Material(
                      color: _isPeriod
                          ? palette.periodSoft
                          : theme.colorScheme.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: _isPeriod
                              ? palette.periodColor
                              : palette.cardBorder,
                        ),
                      ),
                      child: SwitchListTile.adaptive(
                        value: _isPeriod,
                        activeThumbColor: palette.periodColor,
                        onChanged: _isFutureDate
                            ? null
                            : (val) {
                                setState(() {
                                  _isPeriod = val;
                                  if (val && _flow == null) {
                                    _flow = FlowIntensity.medium;
                                  }
                                });
                              },
                        secondary: Icon(
                          Icons.water_drop_rounded,
                          color: palette.periodColor,
                        ),
                        title: const Text(
                          'Día de periodo',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          _isPeriod
                              ? 'Elige la intensidad del sangrado'
                              : 'Actívalo si hoy tuviste sangrado menstrual',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Intensidad del flujo',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: FlowIntensity.values.map((intensity) {
                        final selected = _isPeriod && _flow == intensity;
                        return ChoiceChip(
                          avatar: Icon(
                            intensity.icon,
                            size: 18,
                            color: selected
                                ? Colors.white
                                : palette.periodColor,
                          ),
                          label: Text(intensity.label),
                          selected: selected,
                          selectedColor: palette.periodColor,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : null,
                          ),
                          onSelected: _isFutureDate
                              ? null
                              : (val) {
                                  setState(() {
                                    if (val) {
                                      _isPeriod = true;
                                      _flow = intensity;
                                    } else {
                                      _flow = null;
                                    }
                                  });
                                },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),

                    // 2. Estado de ánimo
                    Text(
                      'Estado de ánimo',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: MoodType.values.map((mood) {
                        final selected = _mood == mood;
                        return ChoiceChip(
                          avatar: Icon(
                            mood.icon,
                            size: 18,
                            color: selected
                                ? Colors.white
                                : palette.ovulationColor,
                          ),
                          label: Text(mood.label),
                          selected: selected,
                          selectedColor: palette.ovulationColor,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : null,
                          ),
                          onSelected: (val) {
                            setState(() {
                              _mood = val ? mood : null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),

                    // 3. Síntomas físicos
                    Text(
                      'Síntomas físicos',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SymptomType.values.map((symptom) {
                        final selected = _symptoms.contains(symptom);
                        return FilterChip(
                          showCheckmark: false,
                          avatar: Icon(
                            symptom.icon,
                            size: 18,
                            color: selected
                                ? Colors.white
                                : palette.fertileColor,
                          ),
                          label: Text(symptom.label),
                          selected: selected,
                          selectedColor: palette.fertileColor,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : null,
                          ),
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _symptoms.add(symptom);
                              } else {
                                _symptoms.remove(symptom);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 22),

                    // 4. Notas personales
                    Text(
                      'Notas personales',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notesController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText:
                            'Escribe cómo te has sentido hoy, medicación, descanso...',
                      ),
                    ),
                    if ((_isPeriod && _flow == FlowIntensity.heavy) ||
                        _symptoms.any(
                          CycleController.painSymptoms.contains,
                        )) ...[
                      const SizedBox(height: 16),
                      const MedicalDisclaimerCard(compact: true),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(top: BorderSide(color: palette.cardBorder)),
                ),
                child: Row(
                  children: [
                    if (widget.initialLog != null &&
                        !widget.initialLog!.isEmpty) ...[
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _handleClear,
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Limpiar'),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _handleSave,
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: const Text('Guardar día'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
