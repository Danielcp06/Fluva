import 'package:flutter/material.dart';
import '../models/cycle_models.dart';

@immutable
class FluvaPalette extends ThemeExtension<FluvaPalette> {
  const FluvaPalette({
    required this.periodColor,
    required this.periodSoft,
    required this.predictedPeriodColor,
    required this.predictedPeriodSoft,
    required this.fertileColor,
    required this.fertileSoft,
    required this.ovulationColor,
    required this.ovulationSoft,
    required this.follicularColor,
    required this.follicularSoft,
    required this.lutealColor,
    required this.lutealSoft,
    required this.cardBorder,
  });

  final Color periodColor;
  final Color periodSoft;
  final Color predictedPeriodColor;
  final Color predictedPeriodSoft;
  final Color fertileColor;
  final Color fertileSoft;
  final Color ovulationColor;
  final Color ovulationSoft;
  final Color follicularColor;
  final Color follicularSoft;
  final Color lutealColor;
  final Color lutealSoft;
  final Color cardBorder;

  Color phaseAccent(CyclePhase phase) {
    switch (phase) {
      case CyclePhase.menstrual:
        return periodColor;
      case CyclePhase.follicular:
        return follicularColor;
      case CyclePhase.ovulation:
        return ovulationColor;
      case CyclePhase.luteal:
        return lutealColor;
    }
  }

  Color phaseBackground(CyclePhase phase) {
    switch (phase) {
      case CyclePhase.menstrual:
        return periodSoft;
      case CyclePhase.follicular:
        return follicularSoft;
      case CyclePhase.ovulation:
        return ovulationSoft;
      case CyclePhase.luteal:
        return lutealSoft;
    }
  }

  static FluvaPalette of(BuildContext context) {
    return Theme.of(context).extension<FluvaPalette>() ?? lightPalette;
  }

  static const FluvaPalette lightPalette = FluvaPalette(
    periodColor: Color(0xFFD96B62),
    periodSoft: Color(0xFFFBEAE8),
    predictedPeriodColor: Color(0xFFE08C84),
    predictedPeriodSoft: Color(0xFFFDF2F0),
    fertileColor: Color(0xFF5B9A82),
    fertileSoft: Color(0xFFE7F4EE),
    ovulationColor: Color(0xFF8874C4),
    ovulationSoft: Color(0xFFEEEAF9),
    follicularColor: Color(0xFF5D938B),
    follicularSoft: Color(0xFFE6F2F0),
    lutealColor: Color(0xFFC98A4B),
    lutealSoft: Color(0xFFF9EFE4),
    cardBorder: Color(0xFFEDE4DF),
  );

  static const FluvaPalette darkPalette = FluvaPalette(
    periodColor: Color(0xFFEB877E),
    periodSoft: Color(0xFF3C2324),
    predictedPeriodColor: Color(0xFFD98A82),
    predictedPeriodSoft: Color(0xFF312022),
    fertileColor: Color(0xFF7BC0A5),
    fertileSoft: Color(0xFF1F352E),
    ovulationColor: Color(0xFFB19FE8),
    ovulationSoft: Color(0xFF2B253D),
    follicularColor: Color(0xFF7CB7AE),
    follicularSoft: Color(0xFF1E3230),
    lutealColor: Color(0xFFE4A86B),
    lutealSoft: Color(0xFF382B1E),
    cardBorder: Color(0xFF332B32),
  );

  @override
  FluvaPalette copyWith({
    Color? periodColor,
    Color? periodSoft,
    Color? predictedPeriodColor,
    Color? predictedPeriodSoft,
    Color? fertileColor,
    Color? fertileSoft,
    Color? ovulationColor,
    Color? ovulationSoft,
    Color? follicularColor,
    Color? follicularSoft,
    Color? lutealColor,
    Color? lutealSoft,
    Color? cardBorder,
  }) {
    return FluvaPalette(
      periodColor: periodColor ?? this.periodColor,
      periodSoft: periodSoft ?? this.periodSoft,
      predictedPeriodColor: predictedPeriodColor ?? this.predictedPeriodColor,
      predictedPeriodSoft: predictedPeriodSoft ?? this.predictedPeriodSoft,
      fertileColor: fertileColor ?? this.fertileColor,
      fertileSoft: fertileSoft ?? this.fertileSoft,
      ovulationColor: ovulationColor ?? this.ovulationColor,
      ovulationSoft: ovulationSoft ?? this.ovulationSoft,
      follicularColor: follicularColor ?? this.follicularColor,
      follicularSoft: follicularSoft ?? this.follicularSoft,
      lutealColor: lutealColor ?? this.lutealColor,
      lutealSoft: lutealSoft ?? this.lutealSoft,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  FluvaPalette lerp(ThemeExtension<FluvaPalette>? other, double t) {
    if (other is! FluvaPalette) return this;
    return FluvaPalette(
      periodColor: Color.lerp(periodColor, other.periodColor, t)!,
      periodSoft: Color.lerp(periodSoft, other.periodSoft, t)!,
      predictedPeriodColor:
          Color.lerp(predictedPeriodColor, other.predictedPeriodColor, t)!,
      predictedPeriodSoft:
          Color.lerp(predictedPeriodSoft, other.predictedPeriodSoft, t)!,
      fertileColor: Color.lerp(fertileColor, other.fertileColor, t)!,
      fertileSoft: Color.lerp(fertileSoft, other.fertileSoft, t)!,
      ovulationColor: Color.lerp(ovulationColor, other.ovulationColor, t)!,
      ovulationSoft: Color.lerp(ovulationSoft, other.ovulationSoft, t)!,
      follicularColor: Color.lerp(follicularColor, other.follicularColor, t)!,
      follicularSoft: Color.lerp(follicularSoft, other.follicularSoft, t)!,
      lutealColor: Color.lerp(lutealColor, other.lutealColor, t)!,
      lutealSoft: Color.lerp(lutealSoft, other.lutealSoft, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

class FluvaTheme {
  FluvaTheme._();

  static ThemeData light() {
    const primary = Color(0xFFD96B62);
    const background = Color(0xFFFBF7F4);
    const surface = Color(0xFFFFFFFF);

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: const Color(0xFF8874C4),
      tertiary: const Color(0xFF5B9A82),
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: const [FluvaPalette.lightPalette],
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFF2B2123),
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: Color(0xFF4A3B3E)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFEDE4DF)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFFBEAE8),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : const Color(0xFF6E5E62),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : const Color(0xFF6E5E62),
            size: 24,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF4A3B3E),
          side: const BorderSide(color: Color(0xFFE2D5CF)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7F1ED),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEAE0DA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const primary = Color(0xFFEB877E);
    const background = Color(0xFF161316);
    const surface = Color(0xFF211C21);

    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      primary: primary,
      secondary: const Color(0xFFB19FE8),
      tertiary: const Color(0xFF7BC0A5),
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: const [FluvaPalette.darkPalette],
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFFF6EEF0),
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: Color(0xFFE3D7DB)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF332B32)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFF3C2324),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : const Color(0xFFAEA0A6),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : const Color(0xFFAEA0A6),
            size: 24,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: const Color(0xFF281211),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFEAE0E3),
          side: const BorderSide(color: Color(0xFF3D333B)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2A242B),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF3B323A)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }
}
