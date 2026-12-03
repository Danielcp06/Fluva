import 'package:flutter/material.dart';

import '../config/fluva_theme.dart';
import '../controllers/cycle_controller.dart';
import '../services/cycle_calculator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  DateTime? _lastPeriodDate;
  int _cycleLength = 28;
  int _periodLength = 5;
  String? _validationError;
  bool _submitting = false;

  Future<void> _pickDate() async {
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final earliest = today.subtract(const Duration(days: 120));
    final initial = _lastPeriodDate != null && !_lastPeriodDate!.isAfter(today)
        ? _lastPeriodDate!
        : today;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: today,
      locale: const Locale('es', 'ES'),
      helpText: 'Primer día de tu último periodo (opcional)',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (picked == null || !mounted) return;
    final normalized = DateUtilsEs.dateOnly(picked);
    setState(() {
      if (normalized.isAfter(today)) {
        _validationError = 'La fecha no puede ser posterior al día de hoy.';
      } else {
        _lastPeriodDate = normalized;
        _validationError = null;
      }
    });
  }

  Future<void> _finishOnboarding() async {
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final earliest = today.subtract(const Duration(days: 180));

    if (_lastPeriodDate != null) {
      if (_lastPeriodDate!.isAfter(today)) {
        setState(() {
          _validationError =
              'Selecciona una fecha igual o anterior a hoy para continuar.';
        });
        return;
      }
      if (_lastPeriodDate!.isBefore(earliest)) {
        setState(() {
          _validationError =
              'Por favor, indica una fecha dentro de los últimos 6 meses.';
        });
        return;
      }
    }

    setState(() {
      _submitting = true;
      _validationError = null;
    });

    await widget.controller.completeOnboarding(
      lastPeriodStart: _lastPeriodDate,
      cycleLength: _cycleLength,
      periodLength: _periodLength,
    );
  }

  Future<void> _skipOnboarding() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    await widget.controller.skipOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: palette.periodSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.spa_rounded,
                          color: palette.periodColor,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fluva',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              'Tu bienestar menstrual, privado y sencillo',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.68,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Configura tu ciclo en un minuto',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Podrás cambiar cualquiera de estos datos más adelante desde Ajustes.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.72,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 1. Fecha del último periodo
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.event_rounded,
                                color: palette.periodColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '¿Recuerdas cuándo empezó tu último periodo? (opcional)',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tu calendario empezará 100% vacío; solo se marcarán los días que tú registres.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.68,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: palette.periodSoft.withValues(
                                  alpha: 0.65,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: palette.periodColor.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _lastPeriodDate != null
                                          ? '${DateUtilsEs.formatDayMonth(_lastPeriodDate!)} de ${_lastPeriodDate!.year}'
                                          : 'Sin seleccionar (opcional)',
                                      style:
                                          theme.textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _lastPeriodDate != null
                                        ? 'Cambiar'
                                        : 'Elegir',
                                    style: TextStyle(
                                      color: palette.periodColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_validationError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _validationError!,
                              style: TextStyle(
                                color: theme.colorScheme.error,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Duración media del ciclo
                  _StepperSettingCard(
                    icon: Icons.autorenew_rounded,
                    accentColor: palette.ovulationColor,
                    title: 'Duración media del ciclo',
                    subtitle:
                        'Días entre el inicio de una regla y la siguiente (habitual: 28 días)',
                    value: _cycleLength,
                    unit: 'días',
                    min: 21,
                    max: 45,
                    onChanged: (val) => setState(() => _cycleLength = val),
                  ),
                  const SizedBox(height: 14),

                  // 3. Duración media del sangrado
                  _StepperSettingCard(
                    icon: Icons.water_drop_outlined,
                    accentColor: palette.fertileColor,
                    title: 'Duración media del sangrado',
                    subtitle: 'Cuántos días suele durar tu regla (habitual: 5 días)',
                    value: _periodLength,
                    unit: 'días',
                    min: 2,
                    max: 10,
                    onChanged: (val) => setState(() => _periodLength = val),
                  ),
                  const SizedBox(height: 18),

                  // Nota de privacidad local
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.follicularSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 20,
                          color: palette.follicularColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Privacidad total: tus registros se guardan 100% en tu dispositivo, sin cuentas externas ni servidores.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _submitting ? null : _finishOnboarding,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Comenzar seguimiento'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _submitting ? null : _skipOnboarding,
                    child: const Text('Saltar por ahora'),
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

class _StepperSettingCard extends StatelessWidget {
  const _StepperSettingCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final int value;
  final String unit;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.outlined(
                  tooltip: 'Restar',
                  onPressed: value > min ? () => onChanged(value - 1) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Text(
                  '$value $unit',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Sumar',
                  onPressed: value < max ? () => onChanged(value + 1) : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
