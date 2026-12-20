import '../patterns/builder/scenario_builder.dart';
import '../patterns/state/task_state.dart';
import 'quest_task.dart';

/// Tek bir oyun oturumunun tüm ilerleme ve puan durumunu temsil eden saf Domain Varlığı.
class GameSession {
  final String id;
  final String scenarioId;
  final DateTime startedAt;
  DateTime? completedAt;
  bool isActive;
  final Map<String, TaskProgressContext> taskProgress;
  final List<String> discoveredClues;

  GameSession({
    required this.id,
    required this.scenarioId,
    required this.startedAt,
    this.completedAt,
    this.isActive = true,
    required this.taskProgress,
    List<String>? discoveredClues,
  }) : discoveredClues = List<String>.from(discoveredClues ?? []);

  /// Seçilen senaryo için sıfırlanmış ilerlemeyle yeni bir oturum başlatır.
  factory GameSession.startNew({
    required String id,
    required Scenario scenario,
    DateTime? startedAt,
  }) {
    final progressMap = <String, TaskProgressContext>{};
    for (final task in scenario.allTasks) {
      progressMap[task.id] = TaskProgressContext(task: task);
    }

    return GameSession(
      id: id,
      scenarioId: scenario.id,
      startedAt: startedAt ?? DateTime.now(),
      isActive: true,
      taskProgress: progressMap,
      discoveredClues: [],
    );
  }

  /// Oturum toplam puanı her zaman kaydedilmiş görev puanlarından hesaplanır.
  int get totalScore =>
      taskProgress.values.fold(0, (sum, p) => sum + p.earnedScore);

  /// Tamamlanmış görevlerin ID kümesi.
  Set<String> get completedTaskIds => taskProgress.values
      .where((p) => p.status == TaskStatus.completed)
      .map((p) => p.task.id)
      .toSet();

  /// Tüm görevler tamamlandıysa true döner.
  bool get isCompleted =>
      taskProgress.isNotEmpty &&
      taskProgress.values.every((p) => p.status == TaskStatus.completed);

  int get totalWrongAttempts =>
      taskProgress.values.fold(0, (sum, p) => sum + p.wrongAttempts);

  int get totalHintsUsed =>
      taskProgress.values.fold(0, (sum, p) => sum + p.distinctHintsUsed);

  /// Yeni keşfedilen bir ipucu parçasını yinelenmeden günlüğe ekler.
  void addDiscoveredClue(String clue) {
    final trimmed = clue.trim();
    if (trimmed.isNotEmpty && !discoveredClues.contains(trimmed)) {
      discoveredClues.add(trimmed);
    }
  }
}
