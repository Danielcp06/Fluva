import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/cycle_models.dart';
import 'cycle_calculator.dart';

class FluvaBackupPayload {
  const FluvaBackupPayload({
    required this.settings,
    required this.logs,
  });

  final CycleSettings settings;
  final List<DailyLog> logs;
}

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  String encodeBackup({
    required CycleSettings settings,
    required Iterable<DailyLog> logs,
  }) {
    final sorted = logs.toList()..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    final map = <String, dynamic>{
      'app': 'Fluva',
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'logs': sorted.map((l) => l.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  FluvaBackupPayload decodeBackup(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'Fluva') {
      throw const FormatException('El archivo no es una copia válida de Fluva.');
    }
    final settingsJson = decoded['settings'];
    final logsJson = decoded['logs'];
    if (settingsJson is! Map<String, dynamic> || logsJson is! List) {
      throw const FormatException('Copia de seguridad incompleta.');
    }

    final settings = CycleSettings.fromJson(settingsJson);
    final logs = logsJson
        .whereType<Map<String, dynamic>>()
        .map((m) => DailyLog.fromMap(m.cast<String, Object?>()))
        .toList();

    return FluvaBackupPayload(settings: settings, logs: logs);
  }

  Future<void> shareBackupJson({
    required CycleSettings settings,
    required Iterable<DailyLog> logs,
  }) async {
    final content = encodeBackup(settings: settings, logs: logs);
    final today = DateUtilsEs.toKey(DateTime.now());
    final fileName = 'Fluva_copia_$today.json';

    if (kIsWeb) {
      await Share.shareXFiles(
        [
          XFile.fromData(
            utf8.encode(content),
            name: fileName,
            mimeType: 'application/json',
          ),
        ],
        subject: 'Copia de seguridad Fluva ($today)',
      );
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content, flush: true);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'Copia de seguridad Fluva ($today)',
      text: 'Copia de seguridad local de mis datos en Fluva.',
    );
  }
}
