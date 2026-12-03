import 'dart:convert';
import 'package:flutter/material.dart';

enum CyclePhase {
  menstrual(
    'menstrual',
    'Fase menstrual',
    'Menstrual',
    'Tu cuerpo se renueva. Prioriza el descanso, el calor suave y alimentos ricos en hierro.',
    Icons.water_drop_rounded,
  ),
  follicular(
    'follicular',
    'Fase folicular',
    'Folicular',
    'Tu energía y claridad mental suben gradualmente. Ideal para retomar proyectos y movimiento activo.',
    Icons.wb_sunny_outlined,
  ),
  ovulation(
    'ovulation',
    'Ovulación',
    'Ovulación',
    'Pico natural de vitalidad y ventana fértil. Buen momento para actividad intensa y vida social.',
    Icons.auto_awesome_rounded,
  ),
  luteal(
    'luteal',
    'Fase lútea',
    'Lútea',
    'Tu ritmo empieza a bajar hacia la calma. Cuida el sueño, hidrátate y opta por carbohidratos complejos.',
    Icons.nightlight_round,
  );

  const CyclePhase(
    this.id,
    this.title,
    this.shortTitle,
    this.summary,
    this.icon,
  );

  final String id;
  final String title;
  final String shortTitle;
  final String summary;
  final IconData icon;
}

enum FlowIntensity {
  spotting('spotting', 'Manchado', Icons.grain_rounded, 1),
  light('light', 'Ligero', Icons.opacity_rounded, 2),
  medium('medium', 'Medio', Icons.water_drop_outlined, 3),
  heavy('heavy', 'Abundante', Icons.water_drop_rounded, 4);

  const FlowIntensity(this.id, this.label, this.icon, this.level);

  final String id;
  final String label;
  final IconData icon;
  final int level;

  static FlowIntensity? fromId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final v in FlowIntensity.values) {
      if (v.id == id) return v;
    }
    return null;
  }
}

enum SymptomType {
  cramps('cramps', 'Cólicos', Icons.healing_rounded),
  headache('headache', 'Dolor de cabeza', Icons.psychology_alt_rounded),
  bloating('bloating', 'Hinchazón', Icons.blur_circular_rounded),
  fatigue('fatigue', 'Fatiga', Icons.battery_2_bar_rounded),
  acne('acne', 'Acné', Icons.face_retouching_natural_rounded),
  backache('backache', 'Dolor lumbar', Icons.accessibility_new_rounded),
  breastTenderness(
    'breast_tenderness',
    'Sensibilidad mamaria',
    Icons.favorite_border_rounded,
  ),
  cravings('cravings', 'Antojos', Icons.cookie_outlined),
  nausea('nausea', 'Náuseas', Icons.sick_outlined),
  insomnia('insomnia', 'Insomnio', Icons.bedtime_off_outlined);

  const SymptomType(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;

  static SymptomType? fromId(String id) {
    for (final v in SymptomType.values) {
      if (v.id == id) return v;
    }
    return null;
  }
}

enum MoodType {
  happy('happy', 'Feliz', Icons.sentiment_very_satisfied_rounded),
  calm('calm', 'Tranquila', Icons.spa_outlined),
  energetic('energetic', 'Con energía', Icons.bolt_rounded),
  sensitive('sensitive', 'Sensible', Icons.volunteer_activism_outlined),
  irritable('irritable', 'Irritable', Icons.flash_on_rounded),
  anxious('anxious', 'Ansiosa', Icons.waves_rounded);

  const MoodType(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;

  static MoodType? fromId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final v in MoodType.values) {
      if (v.id == id) return v;
    }
    return null;
  }
}

enum CalendarDayKind {
  none,
  loggedPeriod,
  predictedPeriod,
  fertileWindow,
  ovulationDay,
}

class DailyLog {
  const DailyLog({
    required this.dateKey,
    this.isPeriod = false,
    this.flow,
    this.symptoms = const [],
    this.mood,
    this.notes = '',
  });

  final String dateKey;
  final bool isPeriod;
  final FlowIntensity? flow;
  final List<SymptomType> symptoms;
  final MoodType? mood;
  final String notes;

  bool get isEmpty =>
      !isPeriod &&
      flow == null &&
      symptoms.isEmpty &&
      mood == null &&
      notes.trim().isEmpty;

  DailyLog copyWith({
    String? dateKey,
    bool? isPeriod,
    FlowIntensity? flow,
    bool clearFlow = false,
    List<SymptomType>? symptoms,
    MoodType? mood,
    bool clearMood = false,
    String? notes,
  }) {
    return DailyLog(
      dateKey: dateKey ?? this.dateKey,
      isPeriod: isPeriod ?? this.isPeriod,
      flow: clearFlow ? null : (flow ?? this.flow),
      symptoms: symptoms ?? this.symptoms,
      mood: clearMood ? null : (mood ?? this.mood),
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'date_key': dateKey,
      'is_period': isPeriod ? 1 : 0,
      'flow': flow?.id,
      'symptoms_json': jsonEncode(symptoms.map((s) => s.id).toList()),
      'mood': mood?.id,
      'notes': notes,
    };
  }

  factory DailyLog.fromMap(Map<String, Object?> map) {
    final rawSymptoms = map['symptoms_json'] as String?;
    final parsedSymptoms = <SymptomType>[];
    if (rawSymptoms != null && rawSymptoms.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSymptoms);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is String) {
              final s = SymptomType.fromId(item);
              if (s != null) parsedSymptoms.add(s);
            }
          }
        }
      } catch (_) {}
    }

    return DailyLog(
      dateKey: map['date_key'] as String,
      isPeriod: ((map['is_period'] as num?)?.toInt() ?? 0) == 1,
      flow: FlowIntensity.fromId(map['flow'] as String?),
      symptoms: parsedSymptoms,
      mood: MoodType.fromId(map['mood'] as String?),
      notes: (map['notes'] as String?) ?? '',
    );
  }
}

class CycleSettings {
  const CycleSettings({
    this.onboardingCompleted = false,
    this.lastPeriodStartKey,
    this.averageCycleLength = 28,
    this.averagePeriodLength = 5,
    this.notifyBeforePeriod = true,
    this.notifyDaysBefore = 2,
    this.notifyFertileWindow = false,
    this.themeMode = ThemeMode.system,
  });

  final bool onboardingCompleted;
  final String? lastPeriodStartKey;
  final int averageCycleLength;
  final int averagePeriodLength;
  final bool notifyBeforePeriod;
  final int notifyDaysBefore;
  final bool notifyFertileWindow;
  final ThemeMode themeMode;

  CycleSettings copyWith({
    bool? onboardingCompleted,
    String? lastPeriodStartKey,
    int? averageCycleLength,
    int? averagePeriodLength,
    bool? notifyBeforePeriod,
    int? notifyDaysBefore,
    bool? notifyFertileWindow,
    ThemeMode? themeMode,
  }) {
    return CycleSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      lastPeriodStartKey: lastPeriodStartKey ?? this.lastPeriodStartKey,
      averageCycleLength: averageCycleLength ?? this.averageCycleLength,
      averagePeriodLength: averagePeriodLength ?? this.averagePeriodLength,
      notifyBeforePeriod: notifyBeforePeriod ?? this.notifyBeforePeriod,
      notifyDaysBefore: notifyDaysBefore ?? this.notifyDaysBefore,
      notifyFertileWindow: notifyFertileWindow ?? this.notifyFertileWindow,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'onboarding_completed': onboardingCompleted,
        'last_period_start_key': lastPeriodStartKey,
        'average_cycle_length': averageCycleLength,
        'average_period_length': averagePeriodLength,
        'notify_before_period': notifyBeforePeriod,
        'notify_days_before': notifyDaysBefore,
        'notify_fertile_window': notifyFertileWindow,
        'theme_mode': themeMode.name,
      };

  factory CycleSettings.fromJson(Map<String, dynamic> json) {
    final themeStr = (json['theme_mode'] as String?) ?? 'system';
    final mode = ThemeMode.values.firstWhere(
      (m) => m.name == themeStr,
      orElse: () => ThemeMode.system,
    );
    return CycleSettings(
      onboardingCompleted: (json['onboarding_completed'] as bool?) ?? false,
      lastPeriodStartKey: json['last_period_start_key'] as String?,
      averageCycleLength:
          ((json['average_cycle_length'] as num?)?.toInt() ?? 28).clamp(20, 45),
      averagePeriodLength:
          ((json['average_period_length'] as num?)?.toInt() ?? 5).clamp(2, 12),
      notifyBeforePeriod: (json['notify_before_period'] as bool?) ?? true,
      notifyDaysBefore:
          ((json['notify_days_before'] as num?)?.toInt() ?? 2).clamp(1, 7),
      notifyFertileWindow: (json['notify_fertile_window'] as bool?) ?? false,
      themeMode: mode,
    );
  }
}

class CycleRecord {
  const CycleRecord({
    required this.startDate,
    required this.periodEndDate,
    required this.periodDurationDays,
    this.cycleLengthDays,
  });

  final DateTime startDate;
  final DateTime periodEndDate;
  final int periodDurationDays;

  /// Nulo cuando es el ciclo actualmente en curso.
  final int? cycleLengthDays;
}
