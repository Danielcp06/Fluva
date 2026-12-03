import '../models/cycle_models.dart';

class DateUtilsEs {
  DateUtilsEs._();

  static const List<String> monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> monthShort = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static const List<String> weekdayShort = [
    'L',
    'M',
    'X',
    'J',
    'V',
    'S',
    'D',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String toKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime fromKey(String key) {
    final parts = key.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String formatDayMonth(DateTime d) =>
      '${d.day} de ${monthNames[d.month - 1].toLowerCase()}';

  static String formatShort(DateTime d) =>
      '${d.day} ${monthShort[d.month - 1]} ${d.year}';

  static String formatMonthYear(DateTime d) =>
      '${monthNames[d.month - 1]} ${d.year}';
}

class CyclePredictionSnapshot {
  const CyclePredictionSnapshot({
    required this.hasCycleData,
    required this.currentCycleDay,
    required this.effectiveCycleLength,
    required this.effectivePeriodLength,
    required this.isUsingLearnedAverage,
    required this.learnedCyclesCount,
    required this.ovulationCycleDay,
    required this.currentPhase,
    required this.daysUntilNextPeriod,
    required this.currentCycleStart,
    required this.nextPeriodStart,
    required this.nextOvulationDate,
    required this.nextFertileStart,
    required this.nextFertileEnd,
    required this.isPeriodToday,
    required this.hasOngoingPeriod,
    required this.history,
    required this.loggedPeriodKeys,
    required this.predictedPeriodKeys,
    required this.fertileKeys,
    required this.ovulationKeys,
  });

  final bool hasCycleData;
  final int currentCycleDay;
  final int effectiveCycleLength;
  final int effectivePeriodLength;

  /// True cuando la media se calcula con ciclos reales registrados (2+ reglas).
  final bool isUsingLearnedAverage;

  /// Cantidad de intervalos válidos de ciclos usados para la media real.
  final int learnedCyclesCount;

  /// Día del ciclo estimado para la ovulación (media_real - 14).
  final int ovulationCycleDay;
  final CyclePhase currentPhase;

  /// Positivo: días que faltan. 0: estimado hoy. Negativo: días de retraso.
  final int daysUntilNextPeriod;
  final DateTime? currentCycleStart;
  final DateTime? nextPeriodStart;
  final DateTime? nextOvulationDate;
  final DateTime? nextFertileStart;
  final DateTime? nextFertileEnd;
  final bool isPeriodToday;
  final bool hasOngoingPeriod;
  final List<CycleRecord> history;
  final Set<String> loggedPeriodKeys;
  final Set<String> predictedPeriodKeys;
  final Set<String> fertileKeys;
  final Set<String> ovulationKeys;

  CalendarDayKind dayKindFor(DateTime date) {
    final key = DateUtilsEs.toKey(date);
    if (loggedPeriodKeys.contains(key)) return CalendarDayKind.loggedPeriod;
    if (predictedPeriodKeys.contains(key)) {
      return CalendarDayKind.predictedPeriod;
    }
    if (ovulationKeys.contains(key)) return CalendarDayKind.ovulationDay;
    if (fertileKeys.contains(key)) return CalendarDayKind.fertileWindow;
    return CalendarDayKind.none;
  }
}

class CycleCalculator {
  CycleCalculator._();

  /// Construye toda la predicción adaptativa, fases e historial a partir de
  /// los registros locales y los ajustes base de la usuaria.
  static CyclePredictionSnapshot compute({
    required Map<String, DailyLog> logsByDate,
    required CycleSettings settings,
    DateTime? referenceDate,
  }) {
    final today = DateUtilsEs.dateOnly(referenceDate ?? DateTime.now());
    final todayKey = DateUtilsEs.toKey(today);

    // 1. Extraer todos los días con sangrado registrado (<= hoy)
    final periodDates = logsByDate.values
        .where((l) => l.isPeriod && l.dateKey.compareTo(todayKey) <= 0)
        .map((l) => DateUtilsEs.fromKey(l.dateKey))
        .toList()
      ..sort((a, b) => a.compareTo(b));

    final loggedPeriodKeys = periodDates.map(DateUtilsEs.toKey).toSet();

    // Fecha de referencia opcional introducida en onboarding cuando indicó que
    // NO tiene la regla ahora mismo pero sí recuerda cuándo empezó su última regla.
    DateTime? onboardingAnchorStart;
    if (settings.lastPeriodStartKey != null &&
        settings.lastPeriodStartKey!.isNotEmpty) {
      try {
        final parsed = DateUtilsEs.fromKey(settings.lastPeriodStartKey!);
        if (!parsed.isAfter(today)) {
          onboardingAnchorStart = parsed;
        }
      } catch (_) {}
    }

    if (periodDates.isEmpty && onboardingAnchorStart == null) {
      final baseCycle = settings.averageCycleLength.clamp(18, 45);
      return CyclePredictionSnapshot(
        hasCycleData: false,
        currentCycleDay: 1,
        effectiveCycleLength: baseCycle,
        effectivePeriodLength: settings.averagePeriodLength.clamp(2, 10),
        isUsingLearnedAverage: false,
        learnedCyclesCount: 0,
        ovulationCycleDay: (baseCycle - 14).clamp(4, 31),
        currentPhase: CyclePhase.follicular,
        daysUntilNextPeriod: baseCycle,
        currentCycleStart: null,
        nextPeriodStart: null,
        nextOvulationDate: null,
        nextFertileStart: null,
        nextFertileEnd: null,
        isPeriodToday: false,
        hasOngoingPeriod: false,
        history: const [],
        loggedPeriodKeys: const {},
        predictedPeriodKeys: const {},
        fertileKeys: const {},
        ovulationKeys: const {},
      );
    }

    // 2. Agrupar días de sangrado reales en episodios (pausa <= 2 días = mismo periodo)
    final episodes = <List<DateTime>>[];
    for (final d in periodDates) {
      if (episodes.isEmpty) {
        episodes.add([d]);
      } else {
        final prev = episodes.last.last;
        if (d.difference(prev).inDays <= 2) {
          episodes.last.add(d);
        } else {
          episodes.add([d]);
        }
      }
    }

    // 3. Construir historial real de ciclos y calcular la media real adaptativa
    // Filtramos valores atípicos (huecos > 50 días o < 16 días, ej. 90 días sin usar la app).
    final history = <CycleRecord>[];
    final validCycleLengths = <int>[];
    final validPeriodLengths = <int>[];

    for (int i = 0; i < episodes.length; i++) {
      final ep = episodes[i];
      final start = ep.first;
      final end = ep.last;
      final periodDays = end.difference(start).inDays + 1;
      if (periodDays >= 1 && periodDays <= 14) {
        validPeriodLengths.add(periodDays);
      }

      int? cycleLen;
      if (i < episodes.length - 1) {
        final nextStart = episodes[i + 1].first;
        cycleLen = nextStart.difference(start).inDays;
        if (cycleLen >= 16 && cycleLen <= 50) {
          validCycleLengths.add(cycleLen);
        }
      }

      history.add(
        CycleRecord(
          startDate: start,
          periodEndDate: end,
          periodDurationDays: periodDays,
          cycleLengthDays: cycleLen,
        ),
      );
    }

    // Usamos hasta los últimos 6 ciclos válidos para mantener la media adaptada a su ritmo reciente
    final recentValidCycles = validCycleLengths.length > 6
        ? validCycleLengths.sublist(validCycleLengths.length - 6)
        : validCycleLengths;

    final isUsingLearnedAverage = recentValidCycles.isNotEmpty;
    final effectiveCycleLength = !isUsingLearnedAverage
        ? settings.averageCycleLength.clamp(18, 45)
        : (recentValidCycles.reduce((a, b) => a + b) /
                recentValidCycles.length)
            .round()
            .clamp(18, 45);

    final effectivePeriodLength = validPeriodLengths.length < 2
        ? settings.averagePeriodLength.clamp(2, 10)
        : (validPeriodLengths.reduce((a, b) => a + b) /
                validPeriodLengths.length)
            .round()
            .clamp(2, 10);

    // 4. Determinar inicio del ciclo actual (episodio real o ancla de última regla del onboarding)
    final bool usingAnchorOnly = episodes.isEmpty && onboardingAnchorStart != null;
    final DateTime currentStart =
        usingAnchorOnly ? onboardingAnchorStart : episodes.last.first;
    final DateTime? latestPeriodDay =
        usingAnchorOnly ? null : episodes.last.last;

    final currentCycleDay = today.difference(currentStart).inDays + 1;
    final isPeriodToday = loggedPeriodKeys.contains(todayKey);
    final hasOngoingPeriod = isPeriodToday ||
        (latestPeriodDay != null &&
            today.difference(latestPeriodDay).inDays == 1);

    final nextPeriodStart =
        currentStart.add(Duration(days: effectiveCycleLength));
    final daysUntilNextPeriod = nextPeriodStart.difference(today).inDays;

    // 5. Lógica de ovulación adaptada: fase lútea estándar de 14 días.
    // Ej: ciclo de 20 días -> día 6 (offset +5); ciclo de 28 días -> día 14 (offset +13).
    final ovulationCycleDay = (effectiveCycleLength - 14).clamp(4, 31);
    final ovulationOffsetDays = ovulationCycleDay - 1;

    final currentOvulation =
        currentStart.add(Duration(days: ovulationOffsetDays));
    final nextOvulation = currentOvulation.isBefore(today)
        ? nextPeriodStart.add(Duration(days: ovulationOffsetDays))
        : currentOvulation;

    // Ventana fértil: los 5 días previos a la ovulación y el día de la ovulación.
    final nextFertileStart = nextOvulation.subtract(const Duration(days: 5));
    final nextFertileEnd = nextOvulation;

    // 6. Fase actual (si entró solo con ancla de última regla y dijo "No tengo la regla ahora",
    // nunca se marca como fase menstrual activa hoy).
    final CyclePhase phase;
    if (isPeriodToday ||
        (!usingAnchorOnly && currentCycleDay <= effectivePeriodLength)) {
      phase = CyclePhase.menstrual;
    } else if ((currentCycleDay - ovulationCycleDay).abs() <= 1) {
      phase = CyclePhase.ovulation;
    } else if (currentCycleDay < ovulationCycleDay) {
      phase = CyclePhase.follicular;
    } else {
      phase = CyclePhase.luteal;
    }

    // 7. Poblar predicciones en calendario (ciclo actual + próximos 4 ciclos)
    final predictedPeriodKeys = <String>{};
    final fertileKeys = <String>{};
    final ovulationKeys = <String>{};

    for (int cycleIdx = 0; cycleIdx <= 4; cycleIdx++) {
      final cycleBase =
          currentStart.add(Duration(days: effectiveCycleLength * cycleIdx));

      if (cycleIdx >= 1) {
        for (int p = 0; p < effectivePeriodLength; p++) {
          final pd = cycleBase.add(Duration(days: p));
          if (!pd.isBefore(today)) {
            final k = DateUtilsEs.toKey(pd);
            if (!loggedPeriodKeys.contains(k)) {
              predictedPeriodKeys.add(k);
            }
          }
        }
      }

      final ovDate = cycleBase.add(Duration(days: ovulationOffsetDays));
      final ovKey = DateUtilsEs.toKey(ovDate);
      if (!loggedPeriodKeys.contains(ovKey) &&
          !predictedPeriodKeys.contains(ovKey)) {
        ovulationKeys.add(ovKey);
      }

      for (int f = -5; f <= -1; f++) {
        final fd = ovDate.add(Duration(days: f));
        final fk = DateUtilsEs.toKey(fd);
        if (!loggedPeriodKeys.contains(fk) &&
            !predictedPeriodKeys.contains(fk)) {
          fertileKeys.add(fk);
        }
      }
    }

    return CyclePredictionSnapshot(
      hasCycleData: true,
      currentCycleDay: currentCycleDay,
      effectiveCycleLength: effectiveCycleLength,
      effectivePeriodLength: effectivePeriodLength,
      isUsingLearnedAverage: isUsingLearnedAverage,
      learnedCyclesCount: recentValidCycles.length,
      ovulationCycleDay: ovulationCycleDay,
      currentPhase: phase,
      daysUntilNextPeriod: daysUntilNextPeriod,
      currentCycleStart: currentStart,
      nextPeriodStart: nextPeriodStart,
      nextOvulationDate: nextOvulation,
      nextFertileStart: nextFertileStart,
      nextFertileEnd: nextFertileEnd,
      isPeriodToday: isPeriodToday,
      hasOngoingPeriod: hasOngoingPeriod,
      history: history.reversed.toList(),
      loggedPeriodKeys: loggedPeriodKeys,
      predictedPeriodKeys: predictedPeriodKeys,
      fertileKeys: fertileKeys,
      ovulationKeys: ovulationKeys,
    );
  }
}
