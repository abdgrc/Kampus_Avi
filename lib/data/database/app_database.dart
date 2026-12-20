import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

/// SQLite veritabanı yöneticisi.
/// Android/iOS platformlarında standart `sqflite`, Windows/Linux/macOS ve
/// test ortamlarında `sqflite_common_ffi` kullanarak şemayı oluşturur.
class AppDatabase {
  static const String databaseName = 'campus_quest.db';
  static const int databaseVersion = 1;

  static const String tableGameSessions = 'game_sessions';
  static const String tableTaskProgress = 'task_progress';
  static const String tableDiscoveredClues = 'discovered_clues';

  static bool _ffiInitialized = false;

  /// Windows, Linux, macOS ve masaüstü test ortamlarında `sqflite_common_ffi`
  /// başlatmasını tek seferlik olarak gerçekleştirir.
  /// Mobil platformlarda (Android/iOS) standart `sqflite` kullanılır.
  static void ensureFfiInitialized() {
    if (_ffiInitialized) return;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  /// Veritabanı bağlantısını açar.
  /// - `inMemory: true`: Testler için izole bellek içi SQLite veritabanı açar.
  /// - `inMemory: false`: Kalıcı `campus_quest.db` dosyasını açar.
  Future<Database> open({bool inMemory = false}) async {
    ensureFfiInitialized();

    final String dbPath;
    if (inMemory) {
      dbPath = inMemoryDatabasePath;
    } else {
      final databasesPath = await getDatabasesPath();
      dbPath = p.join(databasesPath, databaseName);
    }

    return openDatabase(
      dbPath,
      version: databaseVersion,
      singleInstance: !inMemory,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableGameSessions (
            id TEXT PRIMARY KEY,
            scenario_id TEXT NOT NULL,
            started_at TEXT NOT NULL,
            completed_at TEXT,
            is_active INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableTaskProgress (
            session_id TEXT NOT NULL,
            task_id TEXT NOT NULL,
            status TEXT NOT NULL,
            wrong_attempts INTEGER NOT NULL,
            used_hint_indices TEXT NOT NULL,
            earned_score INTEGER NOT NULL,
            PRIMARY KEY (session_id, task_id),
            FOREIGN KEY (session_id)
              REFERENCES $tableGameSessions(id)
              ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableDiscoveredClues (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id TEXT NOT NULL,
            clue_text TEXT NOT NULL,
            UNIQUE(session_id, clue_text),
            FOREIGN KEY (session_id)
              REFERENCES $tableGameSessions(id)
              ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_game_sessions_scenario_active
          ON $tableGameSessions (scenario_id, is_active)
        ''');
      },
    );
  }
}
