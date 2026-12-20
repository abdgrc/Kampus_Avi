import 'package:campus_quest/data/database/app_database.dart';
import 'package:campus_quest/data/repositories/sqlite_game_session_repository.dart';
import 'package:campus_quest/data/seed/silent_campus_scenario.dart';
import 'package:campus_quest/domain/entities/game_session.dart';
import 'package:campus_quest/domain/entities/quest_task.dart';
import 'package:campus_quest/domain/patterns/adapter/station_code_adapter.dart';
import 'package:campus_quest/domain/patterns/builder/scenario_builder.dart';
import 'package:campus_quest/domain/patterns/observer/game_event.dart';
import 'package:campus_quest/domain/services/game_engine_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

class _RecordingListener implements GameEventListener {
  final List<GameEvent> events = [];

  @override
  void onGameEvent(GameEvent event) {
    events.add(event);
  }
}

void main() {
  late Scenario scenario;
  late Database db;
  late SqliteGameSessionRepository repository;

  setUpAll(() {
    AppDatabase.ensureFfiInitialized();
  });

  setUp(() async {
    scenario = buildSilentCampusScenario();
    db = await AppDatabase().open(inMemory: true);
    repository = SqliteGameSessionRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SqliteGameSessionRepository Entegrasyon Testleri', () {
    test(
      '1. Oturum kaydetme ve geri yükleme (uygulama yeniden başlatma simülasyonu)',
      () async {
        // FOREIGN KEY desteğinin aktif olduğunu doğrula
        final fkRows = await db.rawQuery('PRAGMA foreign_keys');
        expect(fkRows.first.values.first, 1);

        final session = GameSession.startNew(
          id: 'session_restore_test',
          scenario: scenario,
          startedAt: DateTime(2026, 5, 1, 14, 30),
        );

        // T1: 1 ipucu + 1 yanlış deneme -> 85 puan ile tamamlansın
        final t1 = session.taskProgress['T1']!;
        t1.scanStation();
        t1.requestHint(0);
        t1.submitAnswer('Yemekhane');
        t1.submitAnswer('Yeraltı Sunucu Odası');
        session.addDiscoveredClue(t1.task.discoveredClue);

        // T2 ve T3 kilitleri açılsın
        session.taskProgress['T2']!.checkPrerequisites(session.completedTaskIds);
        session.taskProgress['T3']!.checkPrerequisites(session.completedTaskIds);

        // T2: InProgress, 2 ipucu (0 ve 1), 2 yanlış deneme
        final t2 = session.taskProgress['T2']!;
        t2.scanStation();
        t2.requestHint(1);
        t2.requestHint(0);
        t2.submitAnswer('YANLIS1');
        t2.submitAnswer('YANLIS2');

        await repository.saveSession(session);

        // Uygulama yeniden başlatılmış gibi yeni repository örneği ile oku
        final restartedRepo = SqliteGameSessionRepository(db);
        final restored = await restartedRepo.getActiveSession(scenario);

        expect(restored, isNotNull);
        expect(restored!.id, session.id);
        expect(restored.scenarioId, scenario.id);
        expect(restored.startedAt, session.startedAt);
        expect(restored.completedAt, isNull);
        expect(restored.isActive, isTrue);
        expect(restored.totalScore, 85);
        expect(restored.discoveredClues, [t1.task.discoveredClue]);

        // T1 doğrulaması
        final restoredT1 = restored.taskProgress['T1']!;
        expect(restoredT1.status, TaskStatus.completed);
        expect(restoredT1.wrongAttempts, 1);
        expect(restoredT1.usedHintIndices, {0});
        expect(restoredT1.earnedScore, 85);

        // T2 doğrulaması (her iki ipucu indeksi ve yanlış denemeler)
        final restoredT2 = restored.taskProgress['T2']!;
        expect(restoredT2.status, TaskStatus.inProgress);
        expect(restoredT2.wrongAttempts, 2);
        expect(restoredT2.usedHintIndices, {0, 1});
        expect(restoredT2.earnedScore, 0);

        // T3 Ready, T4 ve T5 Locked
        expect(restored.taskProgress['T3']!.status, TaskStatus.ready);
        expect(restored.taskProgress['T4']!.status, TaskStatus.locked);
        expect(restored.taskProgress['T5']!.status, TaskStatus.locked);

        // Aynı oturum güncellenip tekrar kaydedildiğinde ipuçları çoğalmamalı
        restored.addDiscoveredClue('Kod Parçası 1: EKO');
        await restartedRepo.saveSession(restored);

        final reloadedAgain = await restartedRepo.getActiveSession(scenario);
        expect(reloadedAgain!.discoveredClues, [
          t1.task.discoveredClue,
          'Kod Parçası 1: EKO',
        ]);
      },
    );

    test(
      '2. Yeni oturum başlatıldığında eski oturum arşivlenir, geçmiş her ikisini de korur',
      () async {
        final publisher = GameEventPublisher();
        final engine = GameEngineService(
          scenario: scenario,
          repository: repository,
          eventPublisher: publisher,
        );
        final qrAdapter = QrPayloadAdapter();

        // İlk oturumda T1 tamamlansın (100 puan)
        final firstSession = await engine.startNewSession();
        await engine.processStationInput(
          session: firstSession,
          rawInput: 'IKCU-ST-01',
          adapter: qrAdapter,
        );
        await engine.submitAnswer(
          session: firstSession,
          taskId: 'T1',
          rawAnswer: 'Yeraltı Sunucu Odası',
        );
        expect(firstSession.totalScore, 100);

        // Yeni oturum başlat -> archiveActiveSessions tetiklenir
        final secondSession = await engine.startNewSession();
        expect(secondSession.id, isNot(firstSession.id));
        expect(secondSession.isActive, isTrue);
        expect(secondSession.totalScore, 0);

        // SQLite üzerinden aktif oturumu doğrula
        final activeFromDb = await repository.getActiveSession(scenario);
        expect(activeFromDb, isNotNull);
        expect(activeFromDb!.id, secondSession.id);
        expect(activeFromDb.isActive, isTrue);
        expect(activeFromDb.totalScore, 0);
        expect(activeFromDb.completedTaskIds, isEmpty);
        expect(activeFromDb.discoveredClues, isEmpty);
        expect(activeFromDb.taskProgress['T1']!.status, TaskStatus.ready);
        expect(activeFromDb.taskProgress['T2']!.status, TaskStatus.locked);

        // Geçmişte her iki oturum da doğru durum ve puanlarla yer almalı
        final history = await repository.getSessionHistory(scenario);
        expect(history, hasLength(2));
        expect(history.first.id, secondSession.id);
        expect(history.first.isActive, isTrue);
        expect(history.first.totalScore, 0);

        expect(history.last.id, firstSession.id);
        expect(history.last.isActive, isFalse);
        expect(history.last.totalScore, 100);
        expect(history.last.completedTaskIds, {'T1'});
      },
    );

    test(
      '3. GameEngineService + SqliteGameSessionRepository uçtan uca T1 -> T3 -> T2 -> T4 -> T5 akışı',
      () async {
        final publisher = GameEventPublisher();
        final listener = _RecordingListener();
        publisher.subscribe(listener);

        final engine = GameEngineService(
          scenario: scenario,
          repository: SqliteGameSessionRepository.fromProvider(() async => db),
          eventPublisher: publisher,
        );
        final qrAdapter = QrPayloadAdapter();
        final manualAdapter = ManualCodeEntryAdapter();

        final session = await engine.startNewSession();

        // T1: 1 ipucu (2 kez açılır -> tek ceza -10) + 1 yanlış (-5) => 85 puan
        await engine.processStationInput(
          session: session,
          rawInput: 'QR: IKCU-ST-01',
          adapter: qrAdapter,
        );
        await engine.requestHint(session: session, taskId: 'T1', hintIndex: 0);
        await engine.requestHint(session: session, taskId: 'T1', hintIndex: 0);
        await engine.submitAnswer(
          session: session,
          taskId: 'T1',
          rawAnswer: 'Spor Salonu',
        );
        await engine.submitAnswer(
          session: session,
          taskId: 'T1',
          rawAnswer: 'Yeraltı Sunucu Odası',
        );

        // T3 (önce Bilgisayar Labı): hatasız => 100 puan
        await engine.processStationInput(
          session: session,
          rawInput: 'campusquest://station/IKCU-ST-03',
          adapter: qrAdapter,
        );
        await engine.submitAnswer(
          session: session,
          taskId: 'T3',
          rawAnswer: '2026',
        );

        // Ara kalıcılık kontrolü: T3 sonrası T4 SQLite'da hala Locked olmalı
        final midReload = await repository.getActiveSession(scenario);
        expect(midReload, isNotNull);
        expect(midReload!.taskProgress['T3']!.status, TaskStatus.completed);
        expect(midReload.taskProgress['T2']!.status, TaskStatus.ready);
        expect(midReload.taskProgress['T4']!.status, TaskStatus.locked);
        expect(midReload.totalScore, 185);

        // T2 (sonra Merkez Kütüphane, elle kod girişiyle): 1 yanlış (-5) => 95 puan
        await engine.processStationInput(
          session: session,
          rawInput: '  ikcu-st-02  ',
          adapter: manualAdapter,
        );
        await engine.submitAnswer(
          session: session,
          taskId: 'T2',
          rawAnswer: 'ABC',
        );
        await engine.submitAnswer(
          session: session,
          taskId: 'T2',
          rawAnswer: 'eko',
        );

        // Ara kalıcılık kontrolü: T2 ve T3 bitince T4 SQLite'da Ready olmalı
        final afterParallelReload = await repository.getActiveSession(scenario);
        expect(
          afterParallelReload!.taskProgress['T4']!.status,
          TaskStatus.ready,
        );
        expect(afterParallelReload.totalScore, 280);

        // T4: hatasız => 100 puan
        await engine.processStationInput(
          session: session,
          rawInput: 'IKCU-ST-04',
          adapter: qrAdapter,
        );
        await engine.submitAnswer(
          session: session,
          taskId: 'T4',
          rawAnswer: 'EKO-2026',
        );

        // T5: hatasız => 100 puan (Toplam: 85 + 100 + 95 + 100 + 100 = 480)
        await engine.processStationInput(
          session: session,
          rawInput: 'IKCU-ST-05',
          adapter: manualAdapter,
        );
        await engine.submitAnswer(
          session: session,
          taskId: 'T5',
          rawAnswer: 'YAPAY',
        );

        // Tamamlanan oturum artık aktif değildir
        final activeAfterFinish = await repository.getActiveSession(scenario);
        expect(activeAfterFinish, isNull);

        // SQLite geçmişinden tamamlanan oturumu geri yükleyip tüm alanları doğrula
        final history = await repository.getSessionHistory(scenario);
        expect(history, hasLength(1));

        final persisted = history.first;
        expect(persisted.id, session.id);
        expect(persisted.isCompleted, isTrue);
        expect(persisted.isActive, isFalse);
        expect(persisted.completedAt, isNotNull);
        expect(persisted.totalScore, 480);
        expect(persisted.totalHintsUsed, 1);
        expect(persisted.totalWrongAttempts, 2);
        expect(persisted.completedTaskIds, {'T1', 'T2', 'T3', 'T4', 'T5'});
        expect(persisted.discoveredClues, hasLength(5));
        expect(persisted.discoveredClues, contains('Kod Parçası 1: EKO'));
        expect(persisted.discoveredClues, contains('Kod Parçası 2: 2026'));
        expect(
          persisted.discoveredClues,
          contains(
            'Arşiv Şifre Notu: Her harfi alfabede 1 geri kaydır (B->A, C->B...)',
          ),
        );

        // Observer olayları doğru sayıda yayımlanmış olmalı
        expect(listener.events.whereType<TaskCompletedEvent>(), hasLength(5));
        final scenarioDoneEvents =
            listener.events.whereType<ScenarioCompletedEvent>().toList();
        expect(scenarioDoneEvents, hasLength(1));
        expect(scenarioDoneEvents.first.totalScore, 480);
      },
    );
  });
}
