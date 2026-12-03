import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/cycle_models.dart';

/// Base de datos SQLite 100% local (coste 0, privacidad total).
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static const String _dbName = 'fluva_local_v1.db';
  static const int _dbVersion = 1;

  Database? _db;
  final Map<String, DailyLog> _memoryFallback = {};
  bool useInMemoryForTests = false;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);
    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE daily_logs (
            date_key TEXT PRIMARY KEY,
            is_period INTEGER NOT NULL DEFAULT 0,
            flow TEXT,
            symptoms_json TEXT NOT NULL DEFAULT '[]',
            mood TEXT,
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');
      },
    );
    return _db!;
  }

  bool get _useMemory => kIsWeb || useInMemoryForTests;

  Future<Map<String, DailyLog>> loadAllLogs() async {
    if (_useMemory) {
      return Map<String, DailyLog>.from(_memoryFallback);
    }
    final db = await _database;
    final rows = await db.query('daily_logs', orderBy: 'date_key ASC');
    return {
      for (final row in rows)
        (row['date_key'] as String): DailyLog.fromMap(row),
    };
  }

  Future<void> upsertLog(DailyLog log) async {
    if (log.isEmpty) {
      await deleteLog(log.dateKey);
      return;
    }
    if (_useMemory) {
      _memoryFallback[log.dateKey] = log;
      return;
    }
    final db = await _database;
    await db.insert(
      'daily_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertMany(List<DailyLog> logs) async {
    if (_useMemory) {
      for (final log in logs) {
        if (log.isEmpty) {
          _memoryFallback.remove(log.dateKey);
        } else {
          _memoryFallback[log.dateKey] = log;
        }
      }
      return;
    }
    final db = await _database;
    await db.transaction((txn) async {
      for (final log in logs) {
        if (log.isEmpty) {
          await txn.delete(
            'daily_logs',
            where: 'date_key = ?',
            whereArgs: [log.dateKey],
          );
        } else {
          await txn.insert(
            'daily_logs',
            log.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<void> deleteLog(String dateKey) async {
    if (_useMemory) {
      _memoryFallback.remove(dateKey);
      return;
    }
    final db = await _database;
    await db.delete(
      'daily_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
    );
  }

  Future<void> replaceAllLogs(List<DailyLog> logs) async {
    if (_useMemory) {
      _memoryFallback
        ..clear()
        ..addEntries(
          logs.where((l) => !l.isEmpty).map((l) => MapEntry(l.dateKey, l)),
        );
      return;
    }
    final db = await _database;
    await db.transaction((txn) async {
      await txn.delete('daily_logs');
      for (final log in logs) {
        if (!log.isEmpty) {
          await txn.insert(
            'daily_logs',
            log.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  Future<void> clearAll() async {
    if (_useMemory) {
      _memoryFallback.clear();
      return;
    }
    final db = await _database;
    await db.delete('daily_logs');
  }
}
