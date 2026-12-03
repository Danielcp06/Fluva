import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/local_database.dart';
import '../data/recommendations_data.dart';
import '../models/cycle_models.dart';
import '../services/backup_service.dart';
import '../services/consent_service.dart';
import '../services/cycle_calculator.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';

class CycleController extends ChangeNotifier {
  CycleController({bool testMode = false}) : _testMode = testMode {
    if (testMode) {
      LocalDatabase.instance.useInMemoryForTests = true;
    }
  }

  final bool _testMode;
  bool _isReady = false;
  CycleSettings _settings = const CycleSettings();
  Map<String, DailyLog> _logs = {};
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool get isReady => _isReady;
  CycleSettings get settings => _settings;
  Map<String, DailyLog> get logs => Map.unmodifiable(_logs);
  DateTime get focusedMonth => _focusedMonth;

  CyclePredictionSnapshot get snapshot => CycleCalculator.compute(
        logsByDate: _logs,
        settings: _settings,
      );

  DailyLog? logForDate(DateTime date) => _logs[DateUtilsEs.toKey(date)];

  DailyLog? get todayLog => logForDate(DateTime.now());

  static const Set<SymptomType> painSymptoms = {
    SymptomType.cramps,
    SymptomType.headache,
    SymptomType.backache,
    SymptomType.nausea,
  };

  /// Indica si hoy hay registrados síntomas de dolor/flujo abundante o si hay
  /// síntomas persistentes repetidos en los últimos 7 días.
  bool get hasPainOrPersistentSymptoms {
    final today = todayLog;
    if (today != null) {
      if (today.flow == FlowIntensity.heavy) return true;
      if (today.symptoms.any(painSymptoms.contains)) return true;
    }

    final now = DateUtilsEs.dateOnly(DateTime.now());
    final recentCounts = <SymptomType, int>{};
    for (int i = 0; i < 7; i++) {
      final key = DateUtilsEs.toKey(now.subtract(Duration(days: i)));
      final log = _logs[key];
      if (log == null) continue;
      for (final s in log.symptoms) {
        final next = (recentCounts[s] ?? 0) + 1;
        recentCounts[s] = next;
        if (next >= 3) return true;
      }
    }
    return false;
  }

  WellnessTip get heroTip => RecommendationsEngine.buildHeroTip(
        snapshot: snapshot,
        todayLog: todayLog,
      );

  List<WellnessTip> get todayRecommendations =>
      RecommendationsEngine.buildTodayFeed(
        snapshot: snapshot,
        todayLog: todayLog,
      );

  /// Conteo de síntomas registrados para la sección de Estadísticas.
  Map<SymptomType, int> get symptomFrequencies {
    final counts = <SymptomType, int>{};
    for (final log in _logs.values) {
      for (final s in log.symptoms) {
        counts[s] = (counts[s] ?? 0) + 1;
      }
    }
    final sortedEntries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in sortedEntries) e.key: e.value};
  }

  Future<void> initialize() async {
    _settings = await SettingsService.instance.load();
    _logs = await LocalDatabase.instance.loadAllLogs();
    _isReady = true;
    notifyListeners();

    if (!_testMode && !kIsWeb) {
      try {
        await ConsentService.instance.gatherConsentIfRequired();
        await MobileAds.instance.initialize();
      } catch (_) {}
      await NotificationService.instance.initialize();
      await NotificationService.instance.syncReminders(
        settings: _settings,
        snapshot: snapshot,
      );
    }
  }

  void changeFocusedMonth(int deltaMonths) {
    _focusedMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + deltaMonths,
    );
    notifyListeners();
  }

  void jumpToCurrentMonth() {
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required bool hasPeriodNow,
    DateTime? periodStartDate,
    required int cycleLength,
    required int periodLength,
  }) async {
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final clampedCycle = cycleLength.clamp(18, 45);
    final clampedPeriod = periodLength.clamp(2, 10);

    String? startKey;
    if (periodStartDate != null) {
      final normalizedStart = DateUtilsEs.dateOnly(periodStartDate);
      if (!normalizedStart.isAfter(today)) {
        startKey = DateUtilsEs.toKey(normalizedStart);

        // Si respondió SÍ ("la tengo ahora"), registramos los días desde el inicio hasta hoy
        if (hasPeriodNow) {
          final daysCount = today.difference(normalizedStart).inDays + 1;
          final cappedDays = daysCount.clamp(1, 14);
          final activePeriodLogs = <DailyLog>[];
          for (int i = 0; i < cappedDays; i++) {
            final d = normalizedStart.add(Duration(days: i));
            if (!d.isAfter(today)) {
              activePeriodLogs.add(
                DailyLog(
                  dateKey: DateUtilsEs.toKey(d),
                  isPeriod: true,
                  flow: FlowIntensity.medium,
                ),
              );
            }
          }
          await LocalDatabase.instance.upsertMany(activePeriodLogs);
          _logs = await LocalDatabase.instance.loadAllLogs();
        }
      }
    }

    _settings = _settings.copyWith(
      onboardingCompleted: true,
      lastPeriodStartKey: startKey,
      averageCycleLength: clampedCycle,
      averagePeriodLength: clampedPeriod,
    );
    await SettingsService.instance.save(_settings);

    if (!_testMode) {
      await NotificationService.instance.requestPermissionsIfNeeded();
      await NotificationService.instance.syncReminders(
        settings: _settings,
        snapshot: snapshot,
      );
    }
    notifyListeners();
  }

  Future<void> skipOnboarding() async {
    _settings = _settings.copyWith(
      onboardingCompleted: true,
      averageCycleLength: 28,
      averagePeriodLength: 5,
    );
    await SettingsService.instance.save(_settings);
    notifyListeners();
  }

  /// Botón rápido en Dashboard: "Registrar periodo" o "Terminar periodo".
  Future<void> toggleQuickPeriodToday() async {
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final todayKey = DateUtilsEs.toKey(today);
    final current = _logs[todayKey];

    if (current != null && current.isPeriod) {
      // Terminar / desmarcar el sangrado de hoy conservando síntomas/notas
      final updated = current.copyWith(isPeriod: false, clearFlow: true);
      await saveDailyLog(updated);
    } else {
      // Si inicia un nuevo periodo hoy y no había sangrado ayer ni anteayer,
      // pre-registra hoy con flujo medio
      final updated = (current ?? DailyLog(dateKey: todayKey)).copyWith(
        isPeriod: true,
        flow: current?.flow ?? FlowIntensity.medium,
      );
      await saveDailyLog(updated);
    }
  }

  Future<void> saveDailyLog(DailyLog log) async {
    await LocalDatabase.instance.upsertLog(log);
    if (log.isEmpty) {
      _logs.remove(log.dateKey);
    } else {
      _logs[log.dateKey] = log;
    }
    if (!_testMode) {
      await NotificationService.instance.syncReminders(
        settings: _settings,
        snapshot: snapshot,
      );
    }
    notifyListeners();
  }

  Future<void> updateSettings(CycleSettings next) async {
    final enablingNotifs = (!settings.notifyBeforePeriod &&
            next.notifyBeforePeriod) ||
        (!settings.notifyFertileWindow && next.notifyFertileWindow);
    _settings = next;
    await SettingsService.instance.save(_settings);

    if (!_testMode) {
      if (enablingNotifs) {
        await NotificationService.instance.requestPermissionsIfNeeded();
      }
      await NotificationService.instance.syncReminders(
        settings: _settings,
        snapshot: snapshot,
      );
    }
    notifyListeners();
  }

  String buildBackupJson() {
    return BackupService.instance.encodeBackup(
      settings: _settings,
      logs: _logs.values,
    );
  }

  Future<void> shareBackup() async {
    await BackupService.instance.shareBackupJson(
      settings: _settings,
      logs: _logs.values,
    );
  }

  Future<int> importBackupJson(String rawJson) async {
    final payload = BackupService.instance.decodeBackup(rawJson);
    await LocalDatabase.instance.replaceAllLogs(payload.logs);
    _logs = await LocalDatabase.instance.loadAllLogs();
    _settings = payload.settings.copyWith(onboardingCompleted: true);
    await SettingsService.instance.save(_settings);
    if (!_testMode) {
      await NotificationService.instance.syncReminders(
        settings: _settings,
        snapshot: snapshot,
      );
    }
    notifyListeners();
    return _logs.length;
  }

  Future<void> resetAllData() async {
    await LocalDatabase.instance.clearAll();
    await SettingsService.instance.clear();
    if (!_testMode) {
      await NotificationService.instance.cancelAll();
    }
    _logs = {};
    _settings = const CycleSettings();
    notifyListeners();
  }
}
