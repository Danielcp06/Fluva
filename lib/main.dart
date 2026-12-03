import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'config/fluva_theme.dart';
import 'controllers/cycle_controller.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = CycleController();
  controller.initialize();
  runApp(FluvaApp(controller: controller));
}

class FluvaApp extends StatelessWidget {
  const FluvaApp({
    super.key,
    required this.controller,
  });

  final CycleController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Fluva',
          debugShowCheckedModeBanner: false,
          theme: FluvaTheme.light(),
          darkTheme: FluvaTheme.dark(),
          themeMode: controller.settings.themeMode,
          locale: const Locale('es', 'ES'),
          supportedLocales: const [
            Locale('es', 'ES'),
            Locale('es'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    if (!controller.isReady) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (!controller.settings.onboardingCompleted) {
      return OnboardingScreen(controller: controller);
    }
    return HomeShell(controller: controller);
  }
}
