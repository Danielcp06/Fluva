import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cycle_models.dart';

class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const String _prefsKey = 'fluva_cycle_settings_v1';

  Future<CycleSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      return const CycleSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return CycleSettings.fromJson(decoded);
      }
    } catch (_) {}
    return const CycleSettings();
  }

  Future<void> save(CycleSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(settings.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}
