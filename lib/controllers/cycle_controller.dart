import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/local_database.dart';
import '../data/recommendations_data.dart';
import '../models/cycle_models.dart';
import '../services/backup_service.dart';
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

  List<WellnessTip> get todayRecommendations =>
      RecommendationsEngine.buildDailyRecommendations(
        phase: snapshot.currentPhase,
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
    required DateTime lastPeriodStart,
    required int cycleLength,
    required int periodLength,
  }) async {
    final today = DateUtilsEs.dateOnly(DateTime.now());
    final start = DateUtilsEs.dateOnly(lastPeriodStart);
    final startKey = DateUtilsEs.toKey(start);

    final initialLogs = <DailyLog>[];
    for (int i = 0; i < periodLength; i++) {
      final d = start.add(Duration(days: i));
      if (!d.isAfter(today)) {
        final key = DateUtilsEs.toKey(d);
        initialLogs.add(
          DailyLog(
            dateKey: key,
            isPeriod: true,
            flow: i == 0 || i == periodLength - 1
                ? FlowIntensity.light
                : FlowIntensity.medium,
          ),
        );
      }
    }

    await LocalDatabase.instance.upsertMany(initialLogs);
    _logs = await LocalDatabase.instance.loadAllLogs();

    _settings = _settings.copyWith(
      onboardingCompleted: true,
      lastPeriodStartKey: startKey,
      averageCycleLength: cycleLength.clamp(21, 45),
      averagePeriodLength: periodLength.clamp(2, 10),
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
