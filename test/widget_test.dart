import 'package:campus_quest/data/seed/silent_campus_scenario.dart';
import 'package:campus_quest/domain/entities/game_session.dart';
import 'package:campus_quest/domain/patterns/builder/scenario_builder.dart';
import 'package:campus_quest/domain/patterns/observer/game_event.dart';
import 'package:campus_quest/domain/repositories/game_session_repository.dart';
import 'package:campus_quest/domain/services/game_engine_service.dart';
import 'package:campus_quest/main.dart';
import 'package:campus_quest/presentation/viewmodels/game_viewmodel.dart';
import 'package:campus_quest/presentation/widgets/audio_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Widget testlerinde FakeAsync / Isolate çakışmasını önlemek için saf bellek içi repository.
class _FakeWidgetSessionRepository implements GameSessionRepository {
  final List<GameSession> _sessions = [];

  @override
  Future<void> saveSession(GameSession session) async {
    _sessions.removeWhere((s) => s.id == session.id);
    _sessions.insert(0, session);
  }

  @override
  Future<GameSession?> getActiveSession(Scenario scenario) async {
    for (final session in _sessions) {
      if (session.scenarioId == scenario.id && session.isActive) {
        return session;
      }
    }
    return null;
  }

  @override
  Future<List<GameSession>> getSessionHistory(Scenario scenario) async {
    return _sessions.where((s) => s.scenarioId == scenario.id).toList();
  }

  @override
  Future<void> archiveActiveSessions(String scenarioId) async {
    for (final session in _sessions) {
      if (session.scenarioId == scenarioId && session.isActive) {
        session.isActive = false;
      }
    }
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('CampusQuestApp ana ekranı sorunsuz açılır', (
    WidgetTester tester,
  ) async {
    final scenario = buildSilentCampusScenario();
    final repository = _FakeWidgetSessionRepository();
    final publisher = GameEventPublisher();
    final engine = GameEngineService(
      scenario: scenario,
      repository: repository,
      eventPublisher: publisher,
    );
    final viewModel = GameViewModel(
      scenario: scenario,
      engineService: engine,
      repository: repository,
      eventPublisher: publisher,
    );
    final audioController = AudioController(initiallyMuted: true);

    await viewModel.initialize();

    await tester.pumpWidget(
      CampusQuestApp(
        viewModel: viewModel,
        audioController: audioController,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('CAMPUS QUEST'), findsOneWidget);
    expect(find.text('PROTOKOL: SESSİZ KAMPÜS'), findsOneWidget);
    expect(find.text('YENİ OYUN BAŞLAT'), findsOneWidget);
    expect(find.byIcon(Icons.volume_off), findsOneWidget);

    // Sonsuz animasyon ve periyodik şimşek zamanlayıcısını temizlemek için ağacı sök
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    viewModel.dispose();
    audioController.dispose();
  });
}
