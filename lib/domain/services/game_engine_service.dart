import '../entities/game_session.dart';
import '../entities/quest_task.dart';
import '../patterns/adapter/station_code_adapter.dart';
import '../patterns/builder/scenario_builder.dart';
import '../patterns/observer/game_event.dart';
import '../patterns/state/task_state.dart';
import '../repositories/game_session_repository.dart';

/// Saf Domain Servisi:
/// Senaryo kurallarını, durum geçişlerini, kalıcılığı (Repository) ve
/// olay yayımlamayı (Observer) tek merkezden orkestre eder.
class GameEngineService {
  static int _sessionSequence = 0;

  final Scenario scenario;
  final GameSessionRepository repository;
  final GameEventPublisher eventPublisher;

  GameEngineService({
    required this.scenario,
    required this.repository,
    required this.eventPublisher,
  });

  /// Mevcut aktif oturumları arşivleyip sıfırlanmış yeni bir oyun oturumu başlatır.
  Future<GameSession> startNewSession() async {
    await repository.archiveActiveSessions(scenario.id);

    final session = GameSession.startNew(
      id: _generateSessionId(),
      scenario: scenario,
    );
    await repository.saveSession(session);
    return session;
  }

  /// Varsa devam eden aktif oturumu repository üzerinden geri yükler.
  Future<GameSession?> resumeActiveSession() {
    return repository.getActiveSession(scenario);
  }

  /// Senaryoya ait geçmiş oturumları döndürür.
  Future<List<GameSession>> getSessionHistory() {
    return repository.getSessionHistory(scenario);
  }

  /// QR veya elle girilen istasyon kodunu Adapter ile doğrular ve görevi başlatır.
  /// Geçersiz biçim veya senaryo dışı kodlar ilerlemeyi, puanı ve yanlış deneme sayısını değiştirmez.
  Future<TaskActionResult> processStationInput({
    required GameSession session,
    required String? rawInput,
    required StationCodeInputAdapter adapter,
  }) async {
    final scanResult = adapter.adapt(rawInput);
    if (!scanResult.isValidFormat || scanResult.normalizedCode == null) {
      return TaskActionResult(
        isSuccess: false,
        message: scanResult.errorMessage ?? 'Geçersiz istasyon kodu.',
      );
    }

    final normalizedCode = scanResult.normalizedCode!;
    final task = scenario.tasksByStationCode[normalizedCode];
    if (task == null) {
      return TaskActionResult(
        isSuccess: false,
        message:
            'Bu istasyon kodu mevcut senaryoya ait değil ($normalizedCode).',
      );
    }

    final progress = session.taskProgress[task.id];
    if (progress == null) {
      return TaskActionResult(
        isSuccess: false,
        message: 'Oturumda bu görev için ilerleme kaydı bulunamadı: ${task.id}',
      );
    }

    final result = progress.scanStation();
    if (result.stateChanged) {
      await repository.saveSession(session);
      eventPublisher.publish(
        TaskStartedEvent(
          sessionId: session.id,
          taskId: task.id,
          stationName: task.stationName,
        ),
      );
    }

    return result;
  }

  /// Belirtilen görev için ipucu ister.
  /// İlk kez açılan ipucu kaydedilip [HintUsedEvent] yayımlanır;
  /// daha önce açılmış ipucunu tekrar görüntülemek ek ceza uygulamaz.
  Future<TaskActionResult> requestHint({
    required GameSession session,
    required String taskId,
    required int hintIndex,
  }) async {
    final progress = session.taskProgress[taskId];
    if (progress == null) {
      return TaskActionResult(
        isSuccess: false,
        message: 'Görev bulunamadı: $taskId',
      );
    }

    final result = progress.requestHint(hintIndex);
    if (result.stateChanged) {
      await repository.saveSession(session);
      eventPublisher.publish(
        HintUsedEvent(
          sessionId: session.id,
          taskId: taskId,
          hintIndex: hintIndex,
          hintText: result.revealedHint ?? progress.task.hints[hintIndex],
        ),
      );
    }

    return result;
  }

  /// Kullanıcının gönderdiği cevabı değerlendirir, önkoşulları günceller,
  /// ÖNCE kalıcı olarak kaydeder ve SONRA ilgili domain olaylarını yayımlar.
  Future<TaskActionResult> submitAnswer({
    required GameSession session,
    required String taskId,
    required String rawAnswer,
  }) async {
    final progress = session.taskProgress[taskId];
    if (progress == null) {
      return TaskActionResult(
        isSuccess: false,
        message: 'Görev bulunamadı: $taskId',
      );
    }

    final task = progress.task;
    final result = progress.submitAnswer(rawAnswer);

    if (!result.isSuccess && result.stateChanged) {
      await repository.saveSession(session);
      eventPublisher.publish(
        WrongAnswerEvent(
          sessionId: session.id,
          taskId: task.id,
          wrongAttempts: progress.wrongAttempts,
        ),
      );
      return result;
    }

    if (result.isSuccess && result.scoreAwarded) {
      session.addDiscoveredClue(task.discoveredClue);

      final completedIds = session.completedTaskIds;
      final unlockedTaskIds = <String>[];
      for (final otherProgress in session.taskProgress.values) {
        if (otherProgress.status == TaskStatus.locked &&
            otherProgress.checkPrerequisites(completedIds)) {
          unlockedTaskIds.add(otherProgress.task.id);
        }
      }

      final scenarioCompleted = session.isCompleted;
      if (scenarioCompleted) {
        session.completedAt = DateTime.now();
        session.isActive = false;
      }

      // Kural: Olaylar YALNIZCA başarılı kalıcı kayıt sonrasında yayımlanır.
      await repository.saveSession(session);

      final guidance = getDynamicGuidance(session, task);
      eventPublisher.publish(
        TaskCompletedEvent(
          sessionId: session.id,
          taskId: task.id,
          stationName: task.stationName,
          earnedScore: progress.earnedScore,
          discoveredClue: task.discoveredClue,
          nextGuidance: guidance,
          unlockedTaskIds: unlockedTaskIds,
        ),
      );

      if (scenarioCompleted) {
        eventPublisher.publish(
          ScenarioCompletedEvent(
            sessionId: session.id,
            scenarioTitle: scenario.title,
            totalScore: session.totalScore,
          ),
        );
      }
    }

    return result;
  }

  /// T2/T3 paralel dalı için dinamik sonraki durak yönlendirmesi üretir.
  /// - T2 bitti, T3 bitmediyse -> Bilgisayar Labı (T3)
  /// - T3 bitti, T2 bitmediyse -> Merkez Kütüphane (T2)
  /// - İkisi de bittiyse -> Öğrenci Merkezi (T4)
  /// - Diğer görevlerde görevin kendi `nextGuidance` metni döner.
  String getDynamicGuidance(GameSession session, QuestTask completedTask) {
    if (completedTask.id == 'T2' || completedTask.id == 'T3') {
      final completedIds = session.completedTaskIds;
      final isT2Completed = completedIds.contains('T2');
      final isT3Completed = completedIds.contains('T3');

      if (isT2Completed && isT3Completed) {
        final t4Station =
            scenario.tasksById['T4']?.stationName ?? 'Öğrenci Merkezi';
        return 'İki kod parçası da elinde! Şimdi $t4Station istasyonuna (T4) '
            'git ve güvenlik kutusunu aç.';
      }

      if (completedTask.id == 'T2' && !isT3Completed) {
        final t3Station =
            scenario.tasksById['T3']?.stationName ?? 'Bilgisayar Labı';
        return 'Proje kodunu buldun! Şimdi port numarasını almak için '
            '$t3Station istasyonuna (T3) git.';
      }

      if (completedTask.id == 'T3' && !isT2Completed) {
        final t2Station =
            scenario.tasksById['T2']?.stationName ?? 'Merkez Kütüphane';
        return 'Port numarasını çözdün! Şimdi proje kodunu bulmak için '
            '$t2Station istasyonuna (T2) git.';
      }
    }

    return completedTask.nextGuidance;
  }

  String _generateSessionId() {
    _sessionSequence += 1;
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return '${scenario.id}_session_${timestamp}_$_sessionSequence';
  }
}
