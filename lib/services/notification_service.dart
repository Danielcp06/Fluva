import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/cycle_models.dart';
import 'cycle_calculator.dart';

/// Servicio de recordatorios locales discretos (coste 0, sin servidores push).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const int _periodReminderId = 1001;
  static const int _fertileReminderId = 1002;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      await _plugin.initialize(initSettings);
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  Future<void> requestPermissionsIfNeeded() async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {}
  }

  Future<void> syncReminders({
    required CycleSettings settings,
    required CyclePredictionSnapshot snapshot,
  }) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancelAll();
      if (!snapshot.hasCycleData) return;

      const androidDetails = AndroidNotificationDetails(
        'fluva_cycle_reminders',
        'Recordatorios del ciclo',
        channelDescription:
            'Avisos discretos antes de tu próximo periodo o ventana fértil',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      final now = DateTime.now();

      if (settings.notifyBeforePeriod && snapshot.nextPeriodStart != null) {
        final targetDate = snapshot.nextPeriodStart!.subtract(
          Duration(days: settings.notifyDaysBefore),
        );
        final scheduled = DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          9,
          30,
        );
        if (scheduled.isAfter(now)) {
          await _plugin.zonedSchedule(
            _periodReminderId,
            'Fluva · Recordatorio',
            'Tu próximo periodo está previsto en ${settings.notifyDaysBefore} ${settings.notifyDaysBefore == 1 ? 'día' : 'días'}.',
            tz.TZDateTime.from(scheduled, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }

      if (settings.notifyFertileWindow && snapshot.nextFertileStart != null) {
        final fStart = snapshot.nextFertileStart!;
        final scheduled = DateTime(
          fStart.year,
          fStart.month,
          fStart.day,
          9,
          30,
        );
        if (scheduled.isAfter(now)) {
          await _plugin.zonedSchedule(
            _fertileReminderId,
            'Fluva · Ventana fértil',
            'Hoy comienza tu ventana fértil estimada.',
            tz.TZDateTime.from(scheduled, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
