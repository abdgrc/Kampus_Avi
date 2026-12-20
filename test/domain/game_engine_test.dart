import 'package:campus_quest/data/seed/silent_campus_scenario.dart';
import 'package:campus_quest/domain/entities/game_session.dart';
import 'package:campus_quest/domain/entities/quest_task.dart';
import 'package:campus_quest/domain/patterns/adapter/station_code_adapter.dart';
import 'package:campus_quest/domain/patterns/builder/scenario_builder.dart';
import 'package:campus_quest/domain/patterns/composite/quest_component.dart';
import 'package:campus_quest/domain/patterns/observer/game_event.dart';
import 'package:campus_quest/domain/patterns/state/task_state.dart';
import 'package:campus_quest/domain/repositories/game_session_repository.dart';
import 'package:campus_quest/domain/services/game_engine_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _StoredTaskProgress {
  final String taskId;
  final TaskStatus status;
  final int wrongAttempts;
  final Set<int> usedHintIndices;
  final int earnedScore;

  _StoredTaskProgress({
    required this.taskId,
    required this.status,
    required this.wrongAttempts,
    required Set<int> usedHintIndices,
    required this.earnedScore,
  }) : usedHintIndices = Set<int>.from(usedHintIndices);
}

class _StoredSession {
  final String id;
  final String scenarioId;
  final DateTime startedAt;
  final DateTime? completedAt;
  bool isActive;
  final Map<String, _StoredTaskProgress> taskProgress;
  final List<String> discoveredClues;
  final int sequenceOrder;

  _StoredSession({
    required this.id,
    required this.scenarioId,
    required this.startedAt,
    required this.completedAt,
    required this.isActive,
    required this.taskProgress,
    required List<String> discoveredClues,
    required this.sequenceOrder,
  }) : discoveredClues = List<String>.from(discoveredClues);
}

/// Birim testler için bellekte çalışan sahte Repository (derin kopya ile gerçek kalıcılığı simüle eder).
class InMemoryGameSessionRepository implements GameSessionRepository {
  final Map<String, _StoredSession> _sessions = {};
  int _counter = 0;
  bool failNextSave = false;

  @override
  Future<void> saveSession(GameSession session) async {
    if (failNextSave) {
      failNextSave = false;
      throw StateError('Simulated persistence failure.');
    }

    final existingOrder = _sessions[session.id]?.sequenceOrder;
    final order = existingOrder ?? ++_counter;

    _sessions[session.id] = _StoredSession(
      id: session.id,
      scenarioId: session.scenarioId,
      startedAt: session.startedAt,
      completedAt: session.completedAt,
      isActive: session.isActive,
      taskProgress: {
        for (final entry in session.taskProgress.entries)
          entry.key: _StoredTaskProgress(
            taskId: entry.key,
            status: entry.value.status,
            wrongAttempts: entry.value.wrongAttempts,
            usedHintIndices: entry.value.usedHintIndices,
            earnedScore: entry.value.earnedScore,
          ),
      },
      discoveredClues: session.discoveredClues,
      sequenceOrder: order,
    );
  }

  @override
  Future<GameSession?> getActiveSession(Scenario scenario) async {
    final active = _sessions.values
        .where((s) => s.scenarioId == scenario.id && s.isActive)
        .toList()
      ..sort((a, b) => b.sequenceOrder.compareTo(a.sequenceOrder));

    if (active.isEmpty) return null;
    return _hydrate(active.first, scenario);
  }

  @override
  Future<List<GameSession>> getSessionHistory(Scenario scenario) async {
    final matching = _sessions.values
        .where((s) => s.scenarioId == scenario.id)
        .toList()
      ..sort((a, b) => b.sequenceOrder.compareTo(a.sequenceOrder));

    return matching.map((stored) => _hydrate(stored, scenario)).toList();
  }

  @override
  Future<void> archiveActiveSessions(String scenarioId) async {
    for (final stored in _sessions.values) {
      if (stored.scenarioId == scenarioId && stored.isActive) {
        stored.isActive = false;
      }
    }
  }

  GameSession _hydrate(_StoredSession stored, Scenario scenario) {
    final restoredProgress = <String, TaskProgressContext>{};
    for (final task in scenario.allTasks) {
      final savedTask = stored.taskProgress[task.id];
      if (savedTask != null) {
        restoredProgress[task.id] = TaskProgressContext(
          task: task,
          initialState: TaskState.fromStatus(savedTask.status),
          wrongAttempts: savedTask.wrongAttempts,
          usedHintIndices: savedTask.usedHintIndices,
          earnedScore: savedTask.earnedScore,
        );
      } else {
        restoredProgress[task.id] = TaskProgressContext(task: task);
      }
    }

    return GameSession(
      id: stored.id,
      scenarioId: stored.scenarioId,
      startedAt: stored.startedAt,
      completedAt: stored.completedAt,
      isActive: stored.isActive,
      taskProgress: restoredProgress,
      discoveredClues: stored.discoveredClues,
    );
  }
}

/// Test amaçlı Observer dinleyicisi: yayımlanan tüm domain olaylarını sırayla kaydeder.
class RecordingGameEventListener implements GameEventListener {
  final List<GameEvent> events = [];

  @override
  void onGameEvent(GameEvent event) {
    events.add(event);
  }

  List<T> eventsOfType<T extends GameEvent>() => events.whereType<T>().toList();

  void clear() => events.clear();
}

QuestTask _makeDummyTask({
  required String id,
  required String stationCode,
  List<String> prerequisites = const [],
}) {
  return QuestTask(
    id: id,
    stationCode: stationCode,
    title: 'Görev $id',
    stationName: 'İstasyon $id',
    storyText: 'Hikaye $id',
    questionText: 'Soru $id',
    answerType: AnswerType.shortText,
    correctAnswer: 'CEVAP',
    hints: const ['İpucu 1', 'İpucu 2'],
    discoveredClue: 'İpucu günlüğü $id',
    nextGuidance: 'Sonraki durak $id',
    prerequisites: prerequisites,
  );
}

void main() {
  late Scenario scenario;
  late InMemoryGameSessionRepository repository;
  late GameEventPublisher publisher;
  late RecordingGameEventListener listener;
  late GameEngineService engine;
  late QrPayloadAdapter qrAdapter;
  late ManualCodeEntryAdapter manualAdapter;

  setUp(() {
    scenario = buildSilentCampusScenario();
    repository = InMemoryGameSessionRepository();
    publisher = GameEventPublisher();
    listener = RecordingGameEventListener();
    publisher.subscribe(listener);
    engine = GameEngineService(
      scenario: scenario,
      repository: repository,
      eventPublisher: publisher,
    );
    qrAdapter = QrPayloadAdapter();
    manualAdapter = ManualCodeEntryAdapter();
  });

  Future<void> completeTask({
    required GameSession session,
    required String stationCode,
    required String taskId,
    required String answer,
    StationCodeInputAdapter? adapter,
  }) async {
    final scanRes = await engine.processStationInput(
      session: session,
      rawInput: stationCode,
      adapter: adapter ?? qrAdapter,
    );
    expect(scanRes.isSuccess, isTrue, reason: 'Scan failed for $taskId');

    final submitRes = await engine.submitAnswer(
      session: session,
      taskId: taskId,
      rawAnswer: answer,
    );
    expect(submitRes.isSuccess, isTrue, reason: 'Submit failed for $taskId');
  }

  group('1. Paralellik (T2 ve T3 herhangi bir sırada; T4 ikisi bitmeden kilitli)', () {
    test('T1 -> T2 -> T3 sırasında T4 ancak ikisi de bitince açılır ve yönlendirme dinamik olur',
        () async {
      final session = await engine.startNewSession();

      expect(session.taskProgress['T1']!.status, TaskStatus.ready);
      expect(session.taskProgress['T2']!.status, TaskStatus.locked);
      expect(session.taskProgress['T3']!.status, TaskStatus.locked);
      expect(session.taskProgress['T4']!.status, TaskStatus.locked);
      expect(session.taskProgress['T5']!.status, TaskStatus.locked);

      // T1 tamamlanınca T2 ve T3 birlikte Ready olur
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-01',
        taskId: 'T1',
        answer: 'Yeraltı Sunucu Odası',
      );
      expect(session.taskProgress['T2']!.status, TaskStatus.ready);
      expect(session.taskProgress['T3']!.status, TaskStatus.ready);
      expect(session.taskProgress['T4']!.status, TaskStatus.locked);

      // Sadece T2 bitince T4 hala Locked kalmalı, yönlendirme Bilgisayar Labı olmalı
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-02',
        taskId: 'T2',
        answer: 'EKO',
      );
      expect(session.taskProgress['T4']!.status, TaskStatus.locked);

      final lockedScanT4 = await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-04',
        adapter: qrAdapter,
      );
      expect(lockedScanT4.isSuccess, isFalse);

      final afterT2Event = listener.eventsOfType<TaskCompletedEvent>().last;
      expect(afterT2Event.taskId, 'T2');
      expect(afterT2Event.unlockedTaskIds, isEmpty);
      expect(afterT2Event.nextGuidance, contains('Bilgisayar Labı'));

      // T3 de bitince T4 Ready olmalı, yönlendirme Öğrenci Merkezi olmalı
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-03',
        taskId: 'T3',
        answer: '2026',
      );
      expect(session.taskProgress['T4']!.status, TaskStatus.ready);

      final afterT3Event = listener.eventsOfType<TaskCompletedEvent>().last;
      expect(afterT3Event.taskId, 'T3');
      expect(afterT3Event.unlockedTaskIds, contains('T4'));
      expect(afterT3Event.nextGuidance, contains('Öğrenci Merkezi'));
    });

    test('T1 -> T3 -> T2 ters sırasında da T4 ikisi bitmeden açılmaz ve yönlendirme dinamik olur',
        () async {
      final session = await engine.startNewSession();

      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-01',
        taskId: 'T1',
        answer: 'Yeraltı Sunucu Odası',
      );

      // Önce T3 tamamlanır -> T4 kilitli kalır, yönlendirme Merkez Kütüphane olur
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-03',
        taskId: 'T3',
        answer: '2026',
      );
      expect(session.taskProgress['T4']!.status, TaskStatus.locked);

      final afterT3Event = listener.eventsOfType<TaskCompletedEvent>().last;
      expect(afterT3Event.taskId, 'T3');
      expect(afterT3Event.unlockedTaskIds, isEmpty);
      expect(afterT3Event.nextGuidance, contains('Merkez Kütüphane'));

      // Sonra T2 tamamlanır -> T4 açılır, yönlendirme Öğrenci Merkezi olur
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-02',
        taskId: 'T2',
        answer: 'EKO',
      );
      expect(session.taskProgress['T4']!.status, TaskStatus.ready);

      final afterT2Event = listener.eventsOfType<TaskCompletedEvent>().last;
      expect(afterT2Event.taskId, 'T2');
      expect(afterT2Event.unlockedTaskIds, contains('T4'));
      expect(afterT2Event.nextGuidance, contains('Öğrenci Merkezi'));
    });
  });

  group('2. Doğrulama (Yanlış cevap & geçersiz/senaryo dışı QR)', () {
    test('Yanlış cevap görevi tamamlamaz, InProgress bırakır ve wrongAttempts artırır',
        () async {
      final session = await engine.startNewSession();

      await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-01',
        adapter: qrAdapter,
      );

      final wrongResult = await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Spor Salonu',
      );

      expect(wrongResult.isSuccess, isFalse);
      expect(wrongResult.stateChanged, isTrue);
      expect(session.taskProgress['T1']!.status, TaskStatus.inProgress);
      expect(session.taskProgress['T1']!.wrongAttempts, 1);
      expect(session.totalScore, 0);
      expect(session.taskProgress['T2']!.status, TaskStatus.locked);

      final wrongEvents = listener.eventsOfType<WrongAnswerEvent>();
      expect(wrongEvents, hasLength(1));
      expect(wrongEvents.first.taskId, 'T1');
      expect(wrongEvents.first.wrongAttempts, 1);
    });

    test('Geçersiz biçimli veya başka senaryoya ait QR ilerlemeyi ve puanı değiştirmez',
        () async {
      final session = await engine.startNewSession();
      final invalidInputs = [
        null,
        '',
        '   ',
        'QR: !!!',
        'campusquest://station/???',
        'INVALID-SCENARIO-99',
        'IKCU-ST-99',
      ];

      for (final raw in invalidInputs) {
        final result = await engine.processStationInput(
          session: session,
          rawInput: raw,
          adapter: qrAdapter,
        );
        expect(result.isSuccess, isFalse, reason: 'Should reject input: $raw');
        expect(result.stateChanged, isFalse);
      }

      expect(session.taskProgress['T1']!.status, TaskStatus.ready);
      expect(session.totalWrongAttempts, 0);
      expect(session.totalScore, 0);
      expect(listener.events, isEmpty);
    });
  });

  group('3. İpucu Cezası İdempotency ve Puan Formülü max(0, 100 - 10H - 5W)', () {
    test('Aynı ipucunun tekrar açılması -10 cezasını tekrar uygulamaz', () async {
      final session = await engine.startNewSession();
      await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-01',
        adapter: qrAdapter,
      );

      // İlk kez ipucu 0 açılır -> -10 ceza, HintUsedEvent yayımlanır
      final firstHint = await engine.requestHint(
        session: session,
        taskId: 'T1',
        hintIndex: 0,
      );
      expect(firstHint.isSuccess, isTrue);
      expect(firstHint.stateChanged, isTrue);
      expect(firstHint.revealedHint, isNotEmpty);

      // Aynı ipucu 0 tekrar açılır -> ceza tekrarlanmaz, yeni olay yayımlanmaz
      final secondHint = await engine.requestHint(
        session: session,
        taskId: 'T1',
        hintIndex: 0,
      );
      expect(secondHint.isSuccess, isTrue);
      expect(secondHint.stateChanged, isFalse);
      expect(secondHint.revealedHint, firstHint.revealedHint);
      expect(session.taskProgress['T1']!.distinctHintsUsed, 1);
      expect(listener.eventsOfType<HintUsedEvent>(), hasLength(1));

      // 2 yanlış deneme + 1 tekil ipucu => 100 - 10*1 - 5*2 = 80
      await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Yemekhane',
      );
      await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Spor Salonu',
      );

      final correct = await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'yeraltı sunucu odası',
      );
      expect(correct.isSuccess, isTrue);
      expect(session.taskProgress['T1']!.earnedScore, 80);
      expect(session.totalScore, 80);
    });

    test('Aşırı ceza puanı 0 altına düşürmez (max(0, ...))', () async {
      final session = await engine.startNewSession();
      await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-01',
        adapter: qrAdapter,
      );

      await engine.requestHint(session: session, taskId: 'T1', hintIndex: 0);
      await engine.requestHint(session: session, taskId: 'T1', hintIndex: 1);
      for (var i = 0; i < 20; i++) {
        await engine.submitAnswer(
          session: session,
          taskId: 'T1',
          rawAnswer: 'Yemekhane',
        );
      }

      final correct = await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Yeraltı Sunucu Odası',
      );
      expect(correct.isSuccess, isTrue);
      expect(session.taskProgress['T1']!.earnedScore, 0);
      expect(session.totalScore, 0);
    });

    test('Hatası ve ipucu olmadan tüm 5 görev tamamlanınca 500 puan ve ScenarioCompletedEvent oluşur',
        () async {
      final session = await engine.startNewSession();

      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-01',
        taskId: 'T1',
        answer: 'Yeraltı Sunucu Odası',
      );
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-02',
        taskId: 'T2',
        answer: 'EKO',
      );
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-03',
        taskId: 'T3',
        answer: '2026',
      );
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-04',
        taskId: 'T4',
        answer: 'EKO-2026',
      );
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-05',
        taskId: 'T5',
        answer: 'YAPAY',
      );

      expect(session.isCompleted, isTrue);
      expect(session.isActive, isFalse);
      expect(session.completedAt, isNotNull);
      expect(session.totalScore, 500);
      expect(session.discoveredClues, contains('Kod Parçası 1: EKO'));
      expect(session.discoveredClues, contains('Kod Parçası 2: 2026'));
      expect(
        session.discoveredClues,
        contains(
          'Arşiv Şifre Notu: Her harfi alfabede 1 geri kaydır (B->A, C->B...)',
        ),
      );

      final scenarioEvents = listener.eventsOfType<ScenarioCompletedEvent>();
      expect(scenarioEvents, hasLength(1));
      expect(scenarioEvents.first.totalScore, 500);
      expect(scenarioEvents.first.scenarioTitle, 'Protokol: Sessiz Kampüs');
    });
  });

  group('4. Ödül İdempotency ve Kalıcı Kayıt Sonrası Olay Yayımlama', () {
    test('Tamamlanmış göreve tekrar doğru cevap veya tekrar QR tarama ek puan vermez',
        () async {
      final session = await engine.startNewSession();

      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-01',
        taskId: 'T1',
        answer: 'Yeraltı Sunucu Odası',
      );
      expect(session.totalScore, 100);

      final completedCountBefore =
          listener.eventsOfType<TaskCompletedEvent>().length;
      final startedCountBefore =
          listener.eventsOfType<TaskStartedEvent>().length;

      // Tekrar doğru cevap gönderme
      final resubmit = await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Yeraltı Sunucu Odası',
      );
      expect(resubmit.isSuccess, isFalse);
      expect(resubmit.scoreAwarded, isFalse);
      expect(resubmit.stateChanged, isFalse);
      expect(session.totalScore, 100);

      // Tekrar QR tarama
      final rescan = await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-01',
        adapter: qrAdapter,
      );
      expect(rescan.isSuccess, isTrue);
      expect(rescan.scoreAwarded, isFalse);
      expect(rescan.stateChanged, isFalse);
      expect(session.totalScore, 100);

      expect(
        listener.eventsOfType<TaskCompletedEvent>().length,
        completedCountBefore,
      );
      expect(
        listener.eventsOfType<TaskStartedEvent>().length,
        startedCountBefore,
      );
    });

    test('Repository kaydı başarısız olursa TaskCompletedEvent yayımlanmaz',
        () async {
      final session = await engine.startNewSession();
      await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-01',
        adapter: qrAdapter,
      );

      repository.failNextSave = true;

      await expectLater(
        () => engine.submitAnswer(
          session: session,
          taskId: 'T1',
          rawAnswer: 'Yeraltı Sunucu Odası',
        ),
        throwsStateError,
      );

      expect(listener.eventsOfType<TaskCompletedEvent>(), isEmpty);
    });
  });

  group('5. Kalıcılık ve Yeni Oturum Yönetimi', () {
    test('Aktif oturum tüm ilerleme, yanlış deneme, ipucu, günlük ve puanla geri yüklenir',
        () async {
      final session = await engine.startNewSession();

      // T1: 1 ipucu + 1 yanlış deneme -> 85 puan ile tamamlansın
      await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-01',
        adapter: qrAdapter,
      );
      await engine.requestHint(session: session, taskId: 'T1', hintIndex: 0);
      await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Yemekhane',
      );
      await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Yeraltı Sunucu Odası',
      );

      // T2: InProgress, 1 yanlış deneme, 1 ipucu açılmış
      await engine.processStationInput(
        session: session,
        rawInput: 'IKCU-ST-02',
        adapter: qrAdapter,
      );
      await engine.requestHint(session: session, taskId: 'T2', hintIndex: 1);
      await engine.submitAnswer(
        session: session,
        taskId: 'T2',
        rawAnswer: 'YANLIS',
      );

      // Uygulama yeniden başlatılmış gibi aktif oturumu geri yükle
      final restored = await engine.resumeActiveSession();
      expect(restored, isNotNull);
      expect(restored!.id, session.id);
      expect(restored.isActive, isTrue);
      expect(restored.totalScore, 85);
      expect(restored.discoveredClues, equals(session.discoveredClues));

      expect(restored.taskProgress['T1']!.status, TaskStatus.completed);
      expect(restored.taskProgress['T1']!.earnedScore, 85);
      expect(restored.taskProgress['T1']!.wrongAttempts, 1);
      expect(restored.taskProgress['T1']!.usedHintIndices, {0});

      expect(restored.taskProgress['T2']!.status, TaskStatus.inProgress);
      expect(restored.taskProgress['T2']!.wrongAttempts, 1);
      expect(restored.taskProgress['T2']!.usedHintIndices, {1});

      expect(restored.taskProgress['T3']!.status, TaskStatus.ready);
      expect(restored.taskProgress['T4']!.status, TaskStatus.locked);
    });

    test('Yeni oturum başlatılınca ilerleme sıfırlanır ve önceki oturum geçmişte korunur',
        () async {
      final firstSession = await engine.startNewSession();
      await completeTask(
        session: firstSession,
        stationCode: 'IKCU-ST-01',
        taskId: 'T1',
        answer: 'Yeraltı Sunucu Odası',
      );
      expect(firstSession.totalScore, 100);

      // Yeni oturum başlat
      final secondSession = await engine.startNewSession();
      expect(secondSession.id, isNot(firstSession.id));
      expect(secondSession.isActive, isTrue);
      expect(secondSession.totalScore, 0);
      expect(secondSession.completedTaskIds, isEmpty);
      expect(secondSession.discoveredClues, isEmpty);
      expect(secondSession.taskProgress['T1']!.status, TaskStatus.ready);
      expect(secondSession.taskProgress['T2']!.status, TaskStatus.locked);

      // Aktif oturum artık ikinci oturumdur
      final active = await engine.resumeActiveSession();
      expect(active!.id, secondSession.id);

      // Geçmişte her iki oturum da vardır ve ilk oturum arşivlenmiş olarak korunur
      final history = await engine.getSessionHistory();
      expect(history, hasLength(2));
      expect(history.first.id, secondSession.id);
      expect(history.first.isActive, isTrue);
      expect(history.last.id, firstSession.id);
      expect(history.last.isActive, isFalse);
      expect(history.last.totalScore, 100);
      expect(history.last.completedTaskIds, {'T1'});
    });
  });

  group('6. Graf Bütünlüğü (ScenarioBuilder Doğrulamaları)', () {
    ScenarioBuilder baseBuilder() {
      return ScenarioBuilder()
          .setId('test_scenario')
          .setTitle('Test Senaryosu')
          .setIntroStory('Giriş hikâyesi')
          .setFinalRevealStory('Final hikâyesi');
    }

    test('Yinelenen görev ID\'si ScenarioValidationException fırlatır', () {
      final group = TaskGroup(
        id: 'G1',
        title: 'Grup 1',
        children: [
          TaskLeaf(_makeDummyTask(id: 'T1', stationCode: 'ST-01')),
          TaskLeaf(_makeDummyTask(id: 'T1', stationCode: 'ST-02')),
        ],
      );

      expect(
        () => baseBuilder().addGroup(group).build(),
        throwsA(isA<ScenarioValidationException>()),
      );
    });

    test('Büyük/küçük harf duyarsız yinelenen istasyon kodu reddedilir', () {
      final group = TaskGroup(
        id: 'G1',
        title: 'Grup 1',
        children: [
          TaskLeaf(_makeDummyTask(id: 'T1', stationCode: 'IKCU-ST-01')),
          TaskLeaf(_makeDummyTask(id: 'T2', stationCode: 'ikcu-st-01')),
        ],
      );

      expect(
        () => baseBuilder().addGroup(group).build(),
        throwsA(isA<ScenarioValidationException>()),
      );
    });

    test('Bilinmeyen önkoşul referansı ScenarioValidationException fırlatır', () {
      final group = TaskGroup(
        id: 'G1',
        title: 'Grup 1',
        children: [
          TaskLeaf(
            _makeDummyTask(
              id: 'T1',
              stationCode: 'ST-01',
              prerequisites: const ['T99'],
            ),
          ),
        ],
      );

      expect(
        () => baseBuilder().addGroup(group).build(),
        throwsA(isA<ScenarioValidationException>()),
      );
    });

    test('Görevin kendisine bağımlı olması reddedilir', () {
      final group = TaskGroup(
        id: 'G1',
        title: 'Grup 1',
        children: [
          TaskLeaf(
            _makeDummyTask(
              id: 'T1',
              stationCode: 'ST-01',
              prerequisites: const ['T1'],
            ),
          ),
        ],
      );

      expect(
        () => baseBuilder().addGroup(group).build(),
        throwsA(isA<ScenarioValidationException>()),
      );
    });

    test('Önkoşul grafında döngüsel bağımlılık (cycle) 3 renkli DFS ile reddedilir',
        () {
      final cyclicGroup = TaskGroup(
        id: 'G1',
        title: 'Döngülü Grup',
        children: [
          TaskLeaf(
            _makeDummyTask(
              id: 'T1',
              stationCode: 'ST-01',
              prerequisites: const ['T3'],
            ),
          ),
          TaskLeaf(
            _makeDummyTask(
              id: 'T2',
              stationCode: 'ST-02',
              prerequisites: const ['T1'],
            ),
          ),
          TaskLeaf(
            _makeDummyTask(
              id: 'T3',
              stationCode: 'ST-03',
              prerequisites: const ['T2'],
            ),
          ),
        ],
      );

      expect(
        () => baseBuilder().addGroup(cyclicGroup).build(),
        throwsA(isA<ScenarioValidationException>()),
      );
    });

    test('Eksik zorunlu alan veya boş grup ScenarioValidationException fırlatır',
        () {
      expect(
        () => ScenarioBuilder()
            .setId('')
            .setTitle('Başlık')
            .setIntroStory('Giriş')
            .setFinalRevealStory('Final')
            .addGroup(
              TaskGroup(
                id: 'G1',
                title: 'Grup 1',
                children: [
                  TaskLeaf(_makeDummyTask(id: 'T1', stationCode: 'ST-01')),
                ],
              ),
            )
            .build(),
        throwsA(isA<ScenarioValidationException>()),
      );

      expect(
        () => baseBuilder()
            .addGroup(TaskGroup(id: 'G1', title: 'Boş Grup', children: const []))
            .build(),
        throwsA(isA<ScenarioValidationException>()),
      );
    });
  });

  group('7. Composite (Grup Tamamlanma Yüzdeleri)', () {
    test('TaskGroup tamamlanma yüzdeleri alt görevlerden dinamik hesaplanır',
        () async {
      final session = await engine.startNewSession();
      final group1 = scenario.groups[0]; // Gölgedeki İzler: T1, T2, T3
      final group2 = scenario.groups[1]; // Büyük Yüzleşme: T4, T5

      expect(group1.id, 'G1');
      expect(group1.totalTaskCount(), 3);
      expect(group2.id, 'G2');
      expect(group2.totalTaskCount(), 2);

      // Başlangıç: %0 - %0
      expect(group1.completionPercentage(session.completedTaskIds), 0.0);
      expect(group2.completionPercentage(session.completedTaskIds), 0.0);

      // T1 bitti: G1 %33.33, G2 %0
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-01',
        taskId: 'T1',
        answer: 'Yeraltı Sunucu Odası',
      );
      expect(
        group1.completionPercentage(session.completedTaskIds),
        closeTo(33.33, 0.01),
      );
      expect(group2.completionPercentage(session.completedTaskIds), 0.0);

      // T2 bitti: G1 %66.67, G2 %0
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-02',
        taskId: 'T2',
        answer: 'EKO',
      );
      expect(
        group1.completionPercentage(session.completedTaskIds),
        closeTo(66.67, 0.01),
      );

      // T3 bitti: G1 %100, G2 %0
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-03',
        taskId: 'T3',
        answer: '2026',
      );
      expect(group1.completionPercentage(session.completedTaskIds), 100.0);
      expect(group2.completionPercentage(session.completedTaskIds), 0.0);

      // T4 bitti: G1 %100, G2 %50
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-04',
        taskId: 'T4',
        answer: 'EKO-2026',
      );
      expect(group2.completionPercentage(session.completedTaskIds), 50.0);

      // T5 bitti: G1 %100, G2 %100
      await completeTask(
        session: session,
        stationCode: 'IKCU-ST-05',
        taskId: 'T5',
        answer: 'YAPAY',
      );
      expect(group2.completionPercentage(session.completedTaskIds), 100.0);
    });
  });

  group('8. Adapter (QrPayloadAdapter & ManualCodeEntryAdapter)', () {
    test('QrPayloadAdapter farklı QR formatlarını aynı domain koduna uyarlar',
        () {
      final plain = qrAdapter.adapt('IKCU-ST-01');
      final prefixed = qrAdapter.adapt('QR: IKCU-ST-01');
      final deepLink = qrAdapter.adapt('campusquest://station/IKCU-ST-01');
      final lowercaseLink =
          qrAdapter.adapt('  campusquest://station/ikcu-st-01  ');

      for (final res in [plain, prefixed, deepLink, lowercaseLink]) {
        expect(res.isValidFormat, isTrue);
        expect(res.normalizedCode, 'IKCU-ST-01');
        expect(res.source, StationCodeSource.qrCamera);
      }
    });

    test('QrPayloadAdapter ve ManualCodeEntryAdapter aynı oyun motoru akışını çalıştırır',
        () async {
      final session = await engine.startNewSession();

      // T1: QR prefix formatı ile başlatılır
      final t1Scan = await engine.processStationInput(
        session: session,
        rawInput: 'QR: IKCU-ST-01',
        adapter: qrAdapter,
      );
      expect(t1Scan.isSuccess, isTrue);
      expect(session.taskProgress['T1']!.status, TaskStatus.inProgress);

      await engine.submitAnswer(
        session: session,
        taskId: 'T1',
        rawAnswer: 'Yeraltı Sunucu Odası',
      );

      // T2: Deep-link QR formatı ile başlatılır
      final t2Scan = await engine.processStationInput(
        session: session,
        rawInput: 'campusquest://station/IKCU-ST-02',
        adapter: qrAdapter,
      );
      expect(t2Scan.isSuccess, isTrue);
      expect(session.taskProgress['T2']!.status, TaskStatus.inProgress);

      // T3: Elle kod girişi (ManualCodeEntryAdapter) ile başlatılır
      final t3Scan = await engine.processStationInput(
        session: session,
        rawInput: '  ikcu-st-03  ',
        adapter: manualAdapter,
      );
      expect(t3Scan.isSuccess, isTrue);
      expect(session.taskProgress['T3']!.status, TaskStatus.inProgress);
      expect(
        listener.eventsOfType<TaskStartedEvent>().map((e) => e.taskId),
        ['T1', 'T2', 'T3'],
      );
    });
  });
}
