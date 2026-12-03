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
  int _step = 0; // 0 = Estado actual, 1 = Duración aproximada
  bool? _hasPeriodNow;
  DateTime? _periodStartDate;
  bool _doesNotRemember = false;
  int _cycleLength = 28;
  int _periodLength = 5;
  String? _validationError;
  bool _submitting = false;

  DateTime get _today => DateUtilsEs.dateOnly(DateTime.now());

  void _selectHasPeriodNow(bool value) {
    setState(() {
      _hasPeriodNow = value;
      _validationError = null;
      if (value) {
        _doesNotRemember = false;
        _periodStartDate = _today;
      } else {
        _periodStartDate = null;
        _doesNotRemember = false;
      }
    });
  }

  Future<void> _pickActivePeriodStart() async {
    final earliest = _today.subtract(const Duration(days: 14));
    final initial = _periodStartDate != null &&
            !_periodStartDate!.isAfter(_today) &&
            !_periodStartDate!.isBefore(earliest)
        ? _periodStartDate!
        : _today;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: _today,
      locale: const Locale('es', 'ES'),
      helpText: '¿Qué día te empezó la regla?',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _periodStartDate = DateUtilsEs.dateOnly(picked);
      _validationError = null;
    });
  }

  Future<void> _pickLastPeriodStart() async {
    final yesterday = _today.subtract(const Duration(days: 1));
    final earliest = _today.subtract(const Duration(days: 120));
    final initial = _periodStartDate != null &&
            !_periodStartDate!.isAfter(yesterday) &&
            !_periodStartDate!.isBefore(earliest)
        ? _periodStartDate!
        : _today.subtract(const Duration(days: 14));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: yesterday,
      locale: const Locale('es', 'ES'),
      helpText: 'Primer día de tu última regla',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _periodStartDate = DateUtilsEs.dateOnly(picked);
      _doesNotRemember = false;
      _validationError = null;
    });
  }

  void _goToStep2() {
    if (_hasPeriodNow == null) {
      setState(() {
        _validationError = 'Indica primero si tienes la regla en este momento.';
      });
      return;
    }
    if (_hasPeriodNow == true && _periodStartDate == null) {
      setState(() {
        _validationError = 'Selecciona qué día te empezó la regla.';
      });
      return;
    }
    if (_hasPeriodNow == false &&
        !_doesNotRemember &&
        _periodStartDate == null) {
      setState(() {
        _validationError =
            'Elige la fecha de tu última regla o pulsa "No me acuerdo".';
      });
      return;
    }

    setState(() {
      _validationError = null;
      _step = 1;
    });
  }

  Future<void> _finishOnboarding() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _validationError = null;
    });

    await widget.controller.completeOnboarding(
      hasPeriodNow: _hasPeriodNow == true,
      periodStartDate: _doesNotRemember ? null : _periodStartDate,
      cycleLength: _cycleLength,
      periodLength: _periodLength,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Cabecera y progreso de paso
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: palette.periodSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.spa_rounded,
                          color: palette.periodColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fluva',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Paso ${_step + 1} de 2',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: palette.periodColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _step == 0 ? 0.5 : 1.0,
                      minHeight: 6,
                      backgroundColor: palette.periodSoft,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        palette.periodColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                key: ValueKey<int>(_step),
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
                children: _step == 0
                    ? _buildStepOne(context, theme, palette)
                    : _buildStepTwo(context, theme, palette),
              ),
            ),

            // Barra inferior de navegación entre pasos
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: _step == 0
                  ? SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _goToStep2,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Siguiente'),
                      ),
                    )
                  : Row(
                      children: [
                        OutlinedButton(
                          onPressed: _submitting
                              ? null
                              : () => setState(() {
                                    _step = 0;
                                    _validationError = null;
                                  }),
                          child: const Text('Atrás'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _submitting ? null : _finishOnboarding,
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Comenzar seguimiento'),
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

  List<Widget> _buildStepOne(
    BuildContext context,
    ThemeData theme,
    FluvaPalette palette,
  ) {
    final yesterday = _today.subtract(const Duration(days: 1));
    final isTodaySelected = _periodStartDate == _today;
    final isYesterdaySelected = _periodStartDate == yesterday;
    final isCustomDateSelected =
        _periodStartDate != null && !isTodaySelected && !isYesterdaySelected;

    return [
      Text(
        '¿Tienes la regla en este momento?',
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Así adaptamos tu calendario desde el primer día sin asumir nada por ti.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
        ),
      ),
      const SizedBox(height: 20),

      // Botones claros Sí / No
      Row(
        children: [
          Expanded(
            child: _BinaryChoiceCard(
              icon: Icons.water_drop_rounded,
              label: 'Sí, la tengo ahora',
              selected: _hasPeriodNow == true,
              accent: palette.periodColor,
              softBg: palette.periodSoft,
              onTap: () => _selectHasPeriodNow(true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _BinaryChoiceCard(
              icon: Icons.check_circle_outline_rounded,
              label: 'No',
              selected: _hasPeriodNow == false,
              accent: palette.follicularColor,
              softBg: palette.follicularSoft,
              onTap: () => _selectHasPeriodNow(false),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),

      // Flujo SÍ: "¿Qué día te empezó?"
      if (_hasPeriodNow == true)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Qué día te empezó?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Hoy'),
                      selected: isTodaySelected,
                      onSelected: (_) => setState(() {
                        _periodStartDate = _today;
                        _validationError = null;
                      }),
                    ),
                    ChoiceChip(
                      label: const Text('Ayer'),
                      selected: isYesterdaySelected,
                      onSelected: (_) => setState(() {
                        _periodStartDate = yesterday;
                        _validationError = null;
                      }),
                    ),
                    ChoiceChip(
                      avatar: const Icon(Icons.calendar_today_rounded, size: 15),
                      label: Text(
                        isCustomDateSelected
                            ? DateUtilsEs.formatDayMonth(_periodStartDate!)
                            : 'Elegir fecha',
                      ),
                      selected: isCustomDateSelected,
                      onSelected: (_) => _pickActivePeriodStart(),
                    ),
                  ],
                ),
                if (_periodStartDate != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    isTodaySelected
                        ? 'Marcaremos hoy como tu primer día de fase menstrual.'
                        : 'Marcaremos desde el ${DateUtilsEs.formatDayMonth(_periodStartDate!)} hasta hoy como regla activa.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

      // Flujo NO: "¿Cuándo fue el primer día de tu última regla?" + "No me acuerdo"
      if (_hasPeriodNow == false)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¿Cuándo fue el primer día de tu última regla?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Calcularemos en qué fase estás hoy y tu próxima regla sin marcarte como menstruando ahora.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.35,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickLastPeriodStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: (!_doesNotRemember && _periodStartDate != null)
                          ? palette.follicularSoft
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (!_doesNotRemember && _periodStartDate != null)
                            ? palette.follicularColor
                            : palette.cardBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_rounded,
                          size: 20,
                          color: palette.follicularColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            (!_doesNotRemember && _periodStartDate != null)
                                ? '${DateUtilsEs.formatDayMonth(_periodStartDate!)} de ${_periodStartDate!.year}'
                                : 'Seleccionar fecha de mi última regla',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Elegir',
                          style: TextStyle(
                            color: palette.follicularColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _doesNotRemember = true;
                        _periodStartDate = null;
                        _validationError = null;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _doesNotRemember
                          ? palette.periodSoft
                          : null,
                      side: BorderSide(
                        color: _doesNotRemember
                            ? palette.periodColor
                            : palette.cardBorder,
                      ),
                      foregroundColor: _doesNotRemember
                          ? palette.periodColor
                          : null,
                    ),
                    icon: Icon(
                      _doesNotRemember
                          ? Icons.check_circle_rounded
                          : Icons.help_outline_rounded,
                      size: 18,
                    ),
                    label: const Text(
                      'No me acuerdo / Lo apuntaré cuando me baje',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                if (_doesNotRemember) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Perfecto: entrarás con el calendario 100% vacío hasta que registres tu primera regla.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

      if (_validationError != null) ...[
        const SizedBox(height: 12),
        Text(
          _validationError!,
          style: TextStyle(
            color: theme.colorScheme.error,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildStepTwo(
    BuildContext context,
    ThemeData theme,
    FluvaPalette palette,
  ) {
    return [
      Text(
        'Duración aproximada',
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Si no lo sabes con exactitud, deja los valores por defecto: Fluva aprenderá tu media real a partir de tus próximos ciclos.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
        ),
      ),
      const SizedBox(height: 20),

      _StepperSettingCard(
        icon: Icons.autorenew_rounded,
        accentColor: palette.ovulationColor,
        title: '¿Cuántos días suele durar tu ciclo?',
        subtitle:
            'Desde el primer día de una regla hasta el inicio de la siguiente (18 a 45 días)',
        value: _cycleLength,
        unit: 'días',
        min: 18,
        max: 45,
        onChanged: (val) => setState(() => _cycleLength = val),
      ),
      const SizedBox(height: 14),

      _StepperSettingCard(
        icon: Icons.water_drop_outlined,
        accentColor: palette.fertileColor,
        title: '¿Cuántos días te dura el sangrado?',
        subtitle: 'Duración habitual de tu menstruación (por defecto 5 días)',
        value: _periodLength,
        unit: 'días',
        min: 2,
        max: 10,
        onChanged: (val) => setState(() => _periodLength = val),
      ),
      const SizedBox(height: 18),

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
                'Privacidad total: tus registros se guardan 100% en tu dispositivo, sin cuentas ni servidores externos.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

class _BinaryChoiceCard extends StatelessWidget {
  const _BinaryChoiceCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.softBg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final Color softBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FluvaPalette.of(context);

    return Material(
      color: selected ? softBg : theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? accent : palette.cardBorder,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
          child: Column(
            children: [
              Icon(
                icon,
                size: 28,
                color: selected
                    ? accent
                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: selected ? accent : null,
                ),
              ),
            ],
          ),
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
