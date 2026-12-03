import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluva/controllers/cycle_controller.dart';
import 'package:fluva/data/recommendations_data.dart';
import 'package:fluva/main.dart';
import 'package:fluva/models/cycle_models.dart';
import 'package:fluva/services/backup_service.dart';
import 'package:fluva/services/cycle_calculator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CycleCalculator y motor inteligente', () {
    test('calcula fase, cuenta atrás, ovulación e historial real', () {
      final refToday = DateTime(2026, 5, 10);
      final logs = <String, DailyLog>{};

      // Ciclo anterior: 13 mar (5 días) -> Ciclo actual: 10 abr (5 días) => 28 días
      for (int i = 0; i < 5; i++) {
        final d1 = DateTime(2026, 3, 13).add(Duration(days: i));
        final d2 = DateTime(2026, 4, 10).add(Duration(days: i));
        logs[DateUtilsEs.toKey(d1)] = DailyLog(
          dateKey: DateUtilsEs.toKey(d1),
          isPeriod: true,
          flow: FlowIntensity.medium,
        );
        logs[DateUtilsEs.toKey(d2)] = DailyLog(
          dateKey: DateUtilsEs.toKey(d2),
          isPeriod: true,
          flow: FlowIntensity.medium,
        );
      }

      final snapshot = CycleCalculator.compute(
        logsByDate: logs,
        settings: const CycleSettings(
          onboardingCompleted: true,
          averageCycleLength: 28,
          averagePeriodLength: 5,
        ),
        referenceDate: refToday,
      );

      expect(snapshot.hasCycleData, isTrue);
      expect(snapshot.effectiveCycleLength, 28);
      expect(snapshot.effectivePeriodLength, 5);
      expect(snapshot.history.length, 2);
      // 10 abr + 28 días = 8 mayo -> el 10 de mayo lleva 2 días de retraso (-2)
      expect(snapshot.daysUntilNextPeriod, -2);
      expect(snapshot.currentPhase, CyclePhase.luteal);
    });

    test('prioriza recomendaciones específicas según síntomas de hoy', () {
      final tips = RecommendationsEngine.buildDailyRecommendations(
        phase: CyclePhase.menstrual,
        todayLog: const DailyLog(
          dateKey: '2026-05-01',
          isPeriod: true,
          symptoms: [SymptomType.cramps],
        ),
      );

      expect(tips, isNotEmpty);
      expect(tips.first.title, contains('cólicos'));
    });

    test('exporta e importa copia de seguridad JSON íntegra', () {
      const settings = CycleSettings(
        onboardingCompleted: true,
        averageCycleLength: 30,
        averagePeriodLength: 4,
        themeMode: ThemeMode.dark,
      );
      const logs = [
        DailyLog(
          dateKey: '2026-05-01',
          isPeriod: true,
          flow: FlowIntensity.heavy,
          symptoms: [SymptomType.fatigue, SymptomType.cramps],
          mood: MoodType.sensitive,
          notes: 'Descanso extra',
        ),
      ];

      final raw = BackupService.instance.encodeBackup(
        settings: settings,
        logs: logs,
      );
      final decoded = BackupService.instance.decodeBackup(raw);

      expect(decoded.settings.averageCycleLength, 30);
      expect(decoded.settings.themeMode, ThemeMode.dark);
      expect(decoded.logs.length, 1);
      expect(decoded.logs.first.notes, 'Descanso extra');
      expect(decoded.logs.first.symptoms, contains(SymptomType.cramps));
    });
  });

  testWidgets(
    'Flujo completo en pantalla compacta (360x780) sin overflows ni errores',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = CycleController(testMode: true);
      await controller.initialize();

      await tester.pumpWidget(FluvaApp(controller: controller));
      await tester.pumpAndSettle();

      // 1. Verifica Onboarding inicial en español
      expect(find.text('Configura tu ciclo en un minuto'), findsOneWidget);
      await tester.tap(find.text('Comenzar seguimiento'));
      await tester.pumpAndSettle();

      // 2. Pantalla Hoy (Dashboard)
      expect(find.text('Recomendación del día'), findsOneWidget);
      expect(find.text('Síntomas'), findsOneWidget);

      // Abrir modal de registro diario, marcar Cólicos y guardar
      await tester.tap(find.text('Síntomas'));
      await tester.pumpAndSettle();
      expect(find.text('Registro diario'), findsOneWidget);
      final sheetScrollable = find.descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Cólicos'),
        150,
        scrollable: sheetScrollable,
      );
      await tester.tap(find.text('Cólicos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar día'));
      await tester.pumpAndSettle();

      // La recomendación destacada cambia dinámicamente por el síntoma Cólicos
      expect(
        find.textContaining('cólicos', findRichText: true),
        findsWidgets,
      );

      // 3. Navegar a Calendario
      await tester.tap(find.text('Calendario'));
      await tester.pumpAndSettle();
      expect(find.text('Ventana fértil'), findsOneWidget);

      // 4. Navegar a Consejos
      await tester.tap(find.text('Consejos'));
      await tester.pumpAndSettle();
      expect(find.text('Recomendaciones para hoy'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Guía y Consejos'), 220);
      await tester.pumpAndSettle();
      expect(find.text('Guía y Consejos'), findsOneWidget);

      // 5. Navegar a Estadísticas
      await tester.tap(find.text('Estadísticas'));
      await tester.pumpAndSettle();
      expect(find.text('Ciclo medio'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Historial de ciclos'), 220);
      await tester.pumpAndSettle();
      expect(find.text('Historial de ciclos'), findsOneWidget);

      // 6. Abrir Ajustes y probar diálogo de importación JSON sin crash de controller
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      expect(find.text('Ajustes'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Importar copia de seguridad (JSON)'),
        200,
      );
      await tester.ensureVisible(
        find.text('Importar copia de seguridad (JSON)'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Importar copia de seguridad (JSON)'));
      await tester.pumpAndSettle();
      expect(find.text('Importar copia JSON'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    },
  );
}
