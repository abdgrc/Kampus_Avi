import 'package:flutter/material.dart';

import 'data/database/app_database.dart';
import 'data/repositories/sqlite_game_session_repository.dart';
import 'data/seed/silent_campus_scenario.dart';
import 'domain/patterns/observer/game_event.dart';
import 'domain/services/game_engine_service.dart';
import 'presentation/theme/pixel_theme.dart';
import 'presentation/viewmodels/game_viewmodel.dart';
import 'presentation/views/home_view.dart';
import 'presentation/widgets/audio_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppDatabase.ensureFfiInitialized();

  final scenario = buildSilentCampusScenario();
  final database = await AppDatabase().open();
  final repository = SqliteGameSessionRepository(database);
  final eventPublisher = GameEventPublisher();
  final engineService = GameEngineService(
    scenario: scenario,
    repository: repository,
    eventPublisher: eventPublisher,
  );
  final viewModel = GameViewModel(
    scenario: scenario,
    engineService: engineService,
    repository: repository,
    eventPublisher: eventPublisher,
  );
  final audioController = AudioController();

  await viewModel.initialize();

  runApp(
    CampusQuestApp(
      viewModel: viewModel,
      audioController: audioController,
    ),
  );
}

class CampusQuestApp extends StatelessWidget {
  final GameViewModel viewModel;
  final AudioController audioController;

  const CampusQuestApp({
    super.key,
    required this.viewModel,
    required this.audioController,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Campus Quest: Protokol Sessiz Kampüs',
      theme: PixelTheme.darkTheme(),
      home: HomeView(
        viewModel: viewModel,
        audioController: audioController,
      ),
    );
  }
}
