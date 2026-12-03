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

  /// Construye toda la predicción, fases e historial a partir de los registros
  /// locales y los ajustes base de la usuaria.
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

    // Si no hay días en BD pero completó onboarding con fecha inicial, usarla de respaldo
    if (periodDates.isEmpty && settings.lastPeriodStartKey != null) {
      final fallbackStart = DateUtilsEs.fromKey(settings.lastPeriodStartKey!);
      if (!fallbackStart.isAfter(today)) {
        for (int i = 0; i < settings.averagePeriodLength; i++) {
          final d = fallbackStart.add(Duration(days: i));
          if (!d.isAfter(today)) {
            periodDates.add(d);
            loggedPeriodKeys.add(DateUtilsEs.toKey(d));
          }
        }
      }
    }

    if (periodDates.isEmpty) {
      return CyclePredictionSnapshot(
        hasCycleData: false,
        currentCycleDay: 1,
        effectiveCycleLength: settings.averageCycleLength,
        effectivePeriodLength: settings.averagePeriodLength,
        currentPhase: CyclePhase.follicular,
        daysUntilNextPeriod: settings.averageCycleLength,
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

    // 2. Agrupar días de sangrado en episodios (si hay <= 2 días de pausa, mismo periodo)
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

    // 3. Construir historial de ciclos y calcular medias reales (filtrando outliers extremos)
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
        if (cycleLen >= 18 && cycleLen <= 50) {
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

    final effectiveCycleLength = validCycleLengths.isEmpty
        ? settings.averageCycleLength
        : ((validCycleLengths.reduce((a, b) => a + b) +
                    settings.averageCycleLength) /
                (validCycleLengths.length + 1))
            .round()
            .clamp(21, 45);

    final effectivePeriodLength = validPeriodLengths.length < 2
        ? settings.averagePeriodLength
        : (validPeriodLengths.reduce((a, b) => a + b) /
                validPeriodLengths.length)
            .round()
            .clamp(2, 10);

    // 4. Ciclo actual y predicciones de los próximos 4 ciclos
    final latestEpisode = episodes.last;
    final currentStart = latestEpisode.first;
    final latestPeriodDay = latestEpisode.last;
    final currentCycleDay = today.difference(currentStart).inDays + 1;
    final isPeriodToday = loggedPeriodKeys.contains(todayKey);
    final hasOngoingPeriod =
        isPeriodToday || today.difference(latestPeriodDay).inDays == 1;

    final nextPeriodStart =
        currentStart.add(Duration(days: effectiveCycleLength));
    final daysUntilNextPeriod = nextPeriodStart.difference(today).inDays;

    // Día estimado de ovulación del ciclo actual: inicio + (ciclo - 14)
    final ovulationOffset = (effectiveCycleLength - 14).clamp(8, 31);
    final currentOvulation = currentStart.add(Duration(days: ovulationOffset));
    final nextOvulation = currentOvulation.isBefore(today)
        ? nextPeriodStart.add(Duration(days: ovulationOffset))
        : currentOvulation;
    final nextFertileStart = nextOvulation.subtract(const Duration(days: 5));
    final nextFertileEnd = nextOvulation.add(const Duration(days: 1));

    // Fase actual
    final CyclePhase phase;
    if (isPeriodToday || currentCycleDay <= effectivePeriodLength) {
      phase = CyclePhase.menstrual;
    } else if ((currentCycleDay - (ovulationOffset + 1)).abs() <= 1) {
      phase = CyclePhase.ovulation;
    } else if (currentCycleDay < ovulationOffset) {
      phase = CyclePhase.follicular;
    } else {
      phase = CyclePhase.luteal;
    }

    // Poblar conjuntos de calendario (ciclo actual + próximos 4 ciclos)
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

      final ovDate = cycleBase.add(Duration(days: ovulationOffset));
      final ovKey = DateUtilsEs.toKey(ovDate);
      if (!loggedPeriodKeys.contains(ovKey) &&
          !predictedPeriodKeys.contains(ovKey)) {
        ovulationKeys.add(ovKey);
      }

      for (int f = -5; f <= 1; f++) {
        if (f == 0) continue;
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
