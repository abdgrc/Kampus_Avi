import 'package:sqflite/sqflite.dart';

import '../../domain/entities/game_session.dart';
import '../../domain/entities/quest_task.dart';
import '../../domain/patterns/builder/scenario_builder.dart';
import '../../domain/patterns/state/task_state.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../database/app_database.dart';

/// Repository Pattern - SQLite Somut Uygulaması.
/// `GameSessionRepository` domain sözleşmesini SQLite veritabanı üzerinde
/// atomik işlemlerle gerçekleştirir.
class SqliteGameSessionRepository implements GameSessionRepository {
  final Future<Database> Function() _databaseProvider;

  /// Açık bir [Database] örneğini doğrudan enjekte eder (DIP / kolay test).
  SqliteGameSessionRepository(Database database)
      : _databaseProvider = (() async => database);

  /// Tembel (lazy) veritabanı sağlayıcı fonksiyonu ile enjekte eder.
  SqliteGameSessionRepository.fromProvider(
    Future<Database> Function() databaseProvider,
  ) : _databaseProvider = databaseProvider;

  @override
  Future<void> saveSession(GameSession session) async {
    final db = await _databaseProvider();

    await db.transaction((txn) async {
      final sessionData = <String, Object?>{
        'id': session.id,
        'scenario_id': session.scenarioId,
        'started_at': session.startedAt.toIso8601String(),
        'completed_at': session.completedAt?.toIso8601String(),
        'is_active': session.isActive ? 1 : 0,
      };

      // Mevcut oturum güncellenirken ON DELETE CASCADE tetiklememek için önce update dene.
      final updatedCount = await txn.update(
        AppDatabase.tableGameSessions,
        sessionData,
        where: 'id = ?',
        whereArgs: [session.id],
      );
      if (updatedCount == 0) {
        await txn.insert(
          AppDatabase.tableGameSessions,
          sessionData,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final progress in session.taskProgress.values) {
        await txn.insert(
          AppDatabase.tableTaskProgress,
          {
            'session_id': session.id,
            'task_id': progress.task.id,
            'status': progress.status.name,
            'wrong_attempts': progress.wrongAttempts,
            'used_hint_indices': _encodeHintIndices(progress.usedHintIndices),
            'earned_score': progress.earnedScore,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final clue in session.discoveredClues) {
        final trimmed = clue.trim();
        if (trimmed.isEmpty) continue;
        await txn.insert(
          AppDatabase.tableDiscoveredClues,
          {
            'session_id': session.id,
            'clue_text': trimmed,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  @override
  Future<GameSession?> getActiveSession(Scenario scenario) async {
    final db = await _databaseProvider();

    final rows = await db.query(
      AppDatabase.tableGameSessions,
      where: 'scenario_id = ? AND is_active = 1',
      whereArgs: [scenario.id],
      orderBy: 'started_at DESC, rowid DESC',
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return _hydrateSession(db, rows.first, scenario);
  }

  @override
  Future<List<GameSession>> getSessionHistory(Scenario scenario) async {
    final db = await _databaseProvider();

    final rows = await db.query(
      AppDatabase.tableGameSessions,
      where: 'scenario_id = ?',
      whereArgs: [scenario.id],
      orderBy: 'started_at DESC, rowid DESC',
    );

    final sessions = <GameSession>[];
    for (final row in rows) {
      sessions.add(await _hydrateSession(db, row, scenario));
    }
    return sessions;
  }

  @override
  Future<void> archiveActiveSessions(String scenarioId) async {
    final db = await _databaseProvider();

    await db.update(
      AppDatabase.tableGameSessions,
      {'is_active': 0},
      where: 'scenario_id = ? AND is_active = 1',
      whereArgs: [scenarioId],
    );
  }

  Future<GameSession> _hydrateSession(
    Database db,
    Map<String, Object?> sessionRow,
    Scenario scenario,
  ) async {
    final sessionId = sessionRow['id'] as String;
    final scenarioId = sessionRow['scenario_id'] as String;
    final startedAt = DateTime.parse(sessionRow['started_at'] as String);
    final completedAtRaw = sessionRow['completed_at'] as String?;
    final completedAt =
        completedAtRaw != null ? DateTime.parse(completedAtRaw) : null;
    final isActive = (sessionRow['is_active'] as int) == 1;

    final progressRows = await db.query(
      AppDatabase.tableTaskProgress,
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );

    final progressByTaskId = <String, Map<String, Object?>>{
      for (final row in progressRows) row['task_id'] as String: row,
    };

    final restoredProgress = <String, TaskProgressContext>{};
    for (final task in scenario.allTasks) {
      final row = progressByTaskId[task.id];
      if (row != null) {
        final status = _parseTaskStatus(row['status'] as String);
        restoredProgress[task.id] = TaskProgressContext(
          task: task,
          initialState: TaskState.fromStatus(status),
          wrongAttempts: row['wrong_attempts'] as int,
          usedHintIndices:
              _decodeHintIndices(row['used_hint_indices'] as String),
          earnedScore: row['earned_score'] as int,
        );
      } else {
        restoredProgress[task.id] = TaskProgressContext(task: task);
      }
    }

    final clueRows = await db.query(
      AppDatabase.tableDiscoveredClues,
      columns: ['clue_text'],
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'id ASC',
    );
    final discoveredClues =
        clueRows.map((row) => row['clue_text'] as String).toList();

    return GameSession(
      id: sessionId,
      scenarioId: scenarioId,
      startedAt: startedAt,
      completedAt: completedAt,
      isActive: isActive,
      taskProgress: restoredProgress,
      discoveredClues: discoveredClues,
    );
  }

  String _encodeHintIndices(Set<int> indices) {
    if (indices.isEmpty) return '';
    final sorted = indices.toList()..sort();
    return sorted.join(',');
  }

  Set<int> _decodeHintIndices(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return <int>{};
    return trimmed
        .split(',')
        .map((part) => int.tryParse(part.trim()))
        .whereType<int>()
        .toSet();
  }

  TaskStatus _parseTaskStatus(String raw) {
    return TaskStatus.values.firstWhere(
      (status) => status.name == raw,
      orElse: () => TaskStatus.locked,
    );
  }
}
