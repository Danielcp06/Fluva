import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fluva/controllers/cycle_controller.dart';
import 'package:fluva/data/recommendations_data.dart';
import 'package:fluva/main.dart';
import 'package:fluva/models/cycle_models.dart';
import 'package:fluva/services/backup_service.dart';
import 'package:fluva/services/cycle_calculator.dart';
import 'package:fluva/widgets/medical_disclaimer_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CycleCalculator y motor inteligente', () {
    test('estado inicial sin registros permanece 100% vacío sin datos ficticios',
        () {
      final snapshot = CycleCalculator.compute(
        logsByDate: const {},
        settings: const CycleSettings(
          onboardingCompleted: true,
          lastPeriodStartKey: '2026-05-01',
          averageCycleLength: 28,
          averagePeriodLength: 5,
        ),
        referenceDate: DateTime(2026, 5, 10),
      );

      expect(snapshot.hasCycleData, isFalse);
      expect(snapshot.loggedPeriodKeys, isEmpty);
      expect(snapshot.predictedPeriodKeys, isEmpty);
      expect(snapshot.history, isEmpty);
    });

    test('calcula fase, retraso, ovulación e historial real', () {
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
    'Flujo completo en pantalla compacta (360x780): estado inicial vacío, avisos y sin overflows',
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

      // 1. Onboarding inicial con opción de saltar y sin datos ficticios
      expect(find.text('Configura tu ciclo en un minuto'), findsOneWidget);
      expect(find.text('Saltar por ahora'), findsOneWidget);
      await tester.tap(find.text('Comenzar seguimiento'));
      await tester.pumpAndSettle();

      // Verifica que tras el onboarding el calendario e historial estén 100% vacíos
      expect(controller.logs, isEmpty);
      expect(controller.snapshot.hasCycleData, isFalse);
      expect(find.text('Tu seguimiento empieza contigo'), findsOneWidget);

      // 2. Navegar a Calendario vacío y verificar mensaje amigable
      await tester.tap(find.text('Calendario'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Tu calendario está vacío'),
        findsOneWidget,
      );

      // 3. Volver a Hoy, abrir modal de registro diario, marcar Cólicos y verificar aviso médico
      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Síntomas'));
      await tester.pumpAndSettle();
      expect(find.text('Registro diario'), findsOneWidget);
      final sheetScrollable = find
          .descendant(
            of: find.byType(DraggableScrollableSheet),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Cólicos'),
        150,
        scrollable: sheetScrollable,
      );
      await tester.tap(find.text('Cólicos'));
      await tester.pumpAndSettle();

      // Debe aparecer el aviso médico obligatorio al seleccionar dolor
      await tester.scrollUntilVisible(
        find.text(MedicalDisclaimerCard.disclaimerText),
        180,
        scrollable: sheetScrollable,
      );
      expect(find.text(MedicalDisclaimerCard.disclaimerText), findsOneWidget);

      await tester.tap(find.text('Guardar día'));
      await tester.pumpAndSettle();

      // 4. Navegar a Consejos y verificar aviso médico obligatorio
      await tester.tap(find.text('Consejos'));
      await tester.pumpAndSettle();
      expect(find.text('Recomendaciones para hoy'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(MedicalDisclaimerCard.disclaimerText),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(MedicalDisclaimerCard.disclaimerText), findsOneWidget);

      // 5. Navegar a Estadísticas
      await tester.tap(find.text('Estadísticas'));
      await tester.pumpAndSettle();
      expect(find.text('Ciclo medio'), findsOneWidget);

      // 6. Probar Borrar todos los datos desde el controlador y verificar limpieza total
      await controller.resetAllData();
      await tester.pumpAndSettle();
      expect(controller.logs, isEmpty);
      expect(controller.settings.onboardingCompleted, isFalse);
      expect(find.text('Configura tu ciclo en un minuto'), findsOneWidget);
    },
  );

  testWidgets(
    'Muestra tarjeta empática de retraso menstrual con causas comunes y aviso médico',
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
      await controller.skipOnboarding();

      // Registrar un periodo iniciado hace 31 días (con ciclo base de 28 -> 3 días de retraso)
      final start = DateUtilsEs.dateOnly(DateTime.now())
          .subtract(const Duration(days: 31));
      for (int i = 0; i < 4; i++) {
        final d = start.add(Duration(days: i));
        await controller.saveDailyLog(
          DailyLog(
            dateKey: DateUtilsEs.toKey(d),
            isPeriod: true,
            flow: FlowIntensity.medium,
          ),
        );
      }

      await tester.pumpWidget(FluvaApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Llevas 3 días de retraso'), findsWidgets);
      await tester.scrollUntilVisible(
        find.textContaining('Estrés físico o emocional'),
        180,
      );
      expect(
        find.textContaining('Estrés físico o emocional'),
        findsOneWidget,
      );
      expect(find.text(MedicalDisclaimerCard.disclaimerText), findsOneWidget);
    },
  );
}
