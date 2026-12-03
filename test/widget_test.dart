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

  group('CycleCalculator adaptativo y motor inteligente', () {
    test('sin registros ni fecha de última regla entra 100% vacío', () {
      final snapshot = CycleCalculator.compute(
        logsByDate: const {},
        settings: const CycleSettings(
          onboardingCompleted: true,
          lastPeriodStartKey: null,
          averageCycleLength: 28,
          averagePeriodLength: 5,
        ),
        referenceDate: DateTime(2026, 5, 10),
      );

      expect(snapshot.hasCycleData, isFalse);
      expect(snapshot.isUsingLearnedAverage, isFalse);
      expect(snapshot.loggedPeriodKeys, isEmpty);
      expect(snapshot.predictedPeriodKeys, isEmpty);
      expect(snapshot.history, isEmpty);
    });

    test(
      'con fecha de última regla en onboarding (NO menstruando ahora) predice fase sin marcar regla hoy',
      () {
        final snapshot = CycleCalculator.compute(
          logsByDate: const {},
          settings: const CycleSettings(
            onboardingCompleted: true,
            lastPeriodStartKey: '2026-05-01',
            averageCycleLength: 28,
            averagePeriodLength: 5,
          ),
          referenceDate: DateTime(2026, 5, 11), // Día 11 del ciclo
        );

        expect(snapshot.hasCycleData, isTrue);
        expect(snapshot.isPeriodToday, isFalse);
        expect(snapshot.loggedPeriodKeys, isEmpty);
        expect(snapshot.currentCycleDay, 11);
        expect(snapshot.currentPhase, CyclePhase.follicular);
        expect(snapshot.ovulationCycleDay, 14);
        expect(snapshot.daysUntilNextPeriod, 18); // 29 mayo - 11 mayo
      },
    );

    test(
      'aprende media real de 20 días (ciclos 20, 21, 20), adapta ovulación al día 6 y filtra huecos de 90 días',
      () {
        final logs = <String, DailyLog>{};
        // Fechas de inicio:
        // Ep1: 1 ene -> Ep2: 21 ene (20d)
        // Ep2: 21 ene -> Ep3: 21 abr (90d -> atípico, debe ignorarse!)
        // Ep3: 21 abr -> Ep4: 12 may (21d)
        // Ep4: 12 may -> Ep5: 1 jun (20d)
        final starts = [
          DateTime(2026, 1, 1),
          DateTime(2026, 1, 21),
          DateTime(2026, 4, 21),
          DateTime(2026, 5, 12),
          DateTime(2026, 6, 1),
        ];

        for (final s in starts) {
          for (int i = 0; i < 4; i++) {
            final d = s.add(Duration(days: i));
            logs[DateUtilsEs.toKey(d)] = DailyLog(
              dateKey: DateUtilsEs.toKey(d),
              isPeriod: true,
              flow: FlowIntensity.medium,
            );
          }
        }

        final snapshot = CycleCalculator.compute(
          logsByDate: logs,
          settings: const CycleSettings(
            onboardingCompleted: true,
            averageCycleLength: 28,
            averagePeriodLength: 5,
          ),
          referenceDate: DateTime(2026, 6, 6), // Día 6 del último ciclo
        );

        expect(snapshot.isUsingLearnedAverage, isTrue);
        expect(snapshot.learnedCyclesCount, 3); // 20, 21, 20 (90 ignorado)
        expect(snapshot.effectiveCycleLength, 20);
        expect(snapshot.ovulationCycleDay, 6); // 20 - 14 = día 6
        expect(snapshot.currentCycleDay, 6);
        expect(snapshot.currentPhase, CyclePhase.ovulation);
        expect(snapshot.nextOvulationDate, DateTime(2026, 6, 6));
        expect(snapshot.nextFertileStart, DateTime(2026, 6, 1));
        expect(snapshot.nextFertileEnd, DateTime(2026, 6, 6));
        expect(snapshot.nextPeriodStart, DateTime(2026, 6, 21));
      },
    );

    test(
      'motor de consejos aplica prioridad inteligente, rotación diaria y límite de 3',
      () {
        final emptySnapshot = CycleCalculator.compute(
          logsByDate: const {},
          settings: const CycleSettings(onboardingCompleted: true),
          referenceDate: DateTime(2026, 6, 1),
        );

        // 1. Estado vacío: devuelve consejo inicial y rota al día siguiente
        final emptyDay1 = RecommendationsEngine.buildHeroTip(
          snapshot: emptySnapshot,
          todayLog: null,
          referenceDate: DateTime(2026, 6, 1),
        );
        final emptyDay1Repeat = RecommendationsEngine.buildHeroTip(
          snapshot: emptySnapshot,
          todayLog: null,
          referenceDate: DateTime(2026, 6, 1),
        );
        final emptyDay2 = RecommendationsEngine.buildHeroTip(
          snapshot: emptySnapshot,
          todayLog: null,
          referenceDate: DateTime(2026, 6, 2),
        );
        expect(emptyDay1.title, emptyDay1Repeat.title);
        expect(emptyDay1.title, isNot(emptyDay2.title));

        // 2. Síntoma registrado hoy tiene prioridad máxima sobre fase o retraso
        final symptomFeed = RecommendationsEngine.buildTodayFeed(
          snapshot: emptySnapshot,
          todayLog: const DailyLog(
            dateKey: '2026-06-01',
            symptoms: [SymptomType.cramps, SymptomType.fatigue, SymptomType.acne],
          ),
          referenceDate: DateTime(2026, 6, 1),
        );
        expect(symptomFeed.length, lessThanOrEqualTo(3));
        expect(symptomFeed.first.tag, contains('Cólicos'));

        // 3. Retraso menstrual tiene prioridad cuando no hay síntomas hoy
        final lateSnapshot = CycleCalculator.compute(
          logsByDate: {
            '2026-05-01': const DailyLog(
              dateKey: '2026-05-01',
              isPeriod: true,
              flow: FlowIntensity.medium,
            ),
          },
          settings: const CycleSettings(
            onboardingCompleted: true,
            averageCycleLength: 28,
          ),
          referenceDate: DateTime(2026, 6, 1), // 3 días de retraso
        );
        final lateHero = RecommendationsEngine.buildHeroTip(
          snapshot: lateSnapshot,
          todayLog: null,
          referenceDate: DateTime(2026, 6, 1),
        );
        expect(lateHero.tag, contains('Retraso menstrual'));
      },
    );

    test('exporta e importa copia de seguridad JSON íntegra', () {
      const settings = CycleSettings(
        onboardingCompleted: true,
        averageCycleLength: 20,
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

      expect(decoded.settings.averageCycleLength, 20);
      expect(decoded.settings.themeMode, ThemeMode.dark);
      expect(decoded.logs.length, 1);
      expect(decoded.logs.first.notes, 'Descanso extra');
      expect(decoded.logs.first.symptoms, contains(SymptomType.cramps));
    });
  });

  testWidgets(
    'Onboarding "No" -> "No me acuerdo" entra 100% vacío y muestra avisos médicos sin overflows (360x780)',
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
      await controller.resetAllData();

      await tester.pumpWidget(FluvaApp(controller: controller));
      await tester.pumpAndSettle();

      // Paso 1: ¿Tienes la regla en este momento? -> No -> No me acuerdo
      expect(find.text('¿Tienes la regla en este momento?'), findsOneWidget);
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      final noRememberBtn = find.text(
        'No me acuerdo / Lo apuntaré cuando me baje',
      );
      await tester.ensureVisible(noRememberBtn);
      await tester.pumpAndSettle();
      await tester.tap(noRememberBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();

      // Paso 2: Duración aproximada -> Comenzar seguimiento
      expect(find.text('Duración aproximada'), findsOneWidget);
      await tester.tap(find.text('Comenzar seguimiento'));
      await tester.pumpAndSettle();

      // Entra 100% vacía y muestra tarjeta única "Tu consejo de hoy"
      expect(controller.logs, isEmpty);
      expect(controller.snapshot.hasCycleData, isFalse);
      expect(find.text('Tu seguimiento empieza contigo'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tu consejo de hoy'),
        180,
      );
      expect(find.text('Tu consejo de hoy'), findsOneWidget);

      // Calendario vacío
      await tester.tap(find.text('Calendario'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tu calendario está vacío'), findsOneWidget);

      // Estadísticas muestra Media actual calculada vs Valor inicial
      await tester.tap(find.text('Estadísticas'));
      await tester.pumpAndSettle();
      expect(find.text('Media actual calculada'), findsOneWidget);
      expect(find.text('Valor inicial'), findsOneWidget);

      // Consejos muestra "Para ti hoy", "Explorar por temas" y aviso médico obligatorio
      await tester.tap(find.text('Consejos'));
      await tester.pumpAndSettle();
      expect(find.text('Para ti hoy'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Explorar por temas'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Explorar por temas'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(MedicalDisclaimerCard.disclaimerText),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(MedicalDisclaimerCard.disclaimerText), findsOneWidget);

      // Abrir Ajustes -> Privacidad y Aviso Legal
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Privacidad y Aviso Legal'),
        220,
      );
      await tester.ensureVisible(find.text('Privacidad y Aviso Legal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacidad y Aviso Legal'));
      await tester.pumpAndSettle();
      expect(find.text('1. Política de Privacidad'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('2. Aviso Médico (Health Disclaimer)'),
        220,
      );
      expect(find.text('2. Aviso Médico (Health Disclaimer)'), findsOneWidget);
    },
  );

  testWidgets(
    'Onboarding "Sí, la tengo ahora" -> "Ayer" marca regla activa en fase menstrual',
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
      await controller.resetAllData();

      await tester.pumpWidget(FluvaApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sí, la tengo ahora'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ayer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comenzar seguimiento'));
      await tester.pumpAndSettle();

      expect(controller.snapshot.isPeriodToday, isTrue);
      expect(controller.snapshot.currentPhase, CyclePhase.menstrual);
      expect(controller.snapshot.loggedPeriodKeys.length, 2);
      expect(find.text('Terminar periodo'), findsOneWidget);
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
      await controller.resetAllData();
      await controller.skipOnboarding();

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
