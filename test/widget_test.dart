import 'package:campus_quest/data/database/app_database.dart';
import 'package:campus_quest/data/repositories/sqlite_game_session_repository.dart';
import 'package:campus_quest/data/seed/silent_campus_scenario.dart';
import 'package:campus_quest/domain/patterns/observer/game_event.dart';
import 'package:campus_quest/domain/services/game_engine_service.dart';
import 'package:campus_quest/main.dart';
import 'package:campus_quest/presentation/viewmodels/game_viewmodel.dart';
import 'package:campus_quest/presentation/widgets/audio_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppDatabase.ensureFfiInitialized();
  });

  testWidgets('CampusQuestApp ana ekranı sorunsuz açılır', (
    WidgetTester tester,
  ) async {
    final Database db = await AppDatabase().open(inMemory: true);
    final scenario = buildSilentCampusScenario();
    final repository = SqliteGameSessionRepository(db);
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

    expect(find.text('CAMPUS QUEST'), findsOneWidget);
    expect(find.text('YENİ OYUN BAŞLAT'), findsOneWidget);
    expect(find.byIcon(Icons.volume_off), findsOneWidget);

    // Timer ve AnimationController temizliği için ağacı sök
    await tester.pumpWidget(const SizedBox.shrink());
    viewModel.dispose();
    audioController.dispose();
    await db.close();
  });
}
