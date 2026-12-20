import '../../entities/quest_task.dart';
import '../composite/quest_component.dart';

/// Senaryo kurulumu sırasında doğrulama ihlallerinde fırlatılan domain istisnası.
class ScenarioValidationException implements Exception {
  final String message;

  const ScenarioValidationException(this.message);

  @override
  String toString() => 'ScenarioValidationException: $message';
}

/// Saf ve değişmez (immutable) Domain Varlığı:
/// Doğrulanmış bir kampüs macerası senaryosunu, görev gruplarını ve
/// hızlı erişim indekslerini tutar.
class Scenario {
  final String id;
  final String title;
  final String introStory;
  final String finalRevealStory;

  /// Senaryodaki adlandırılmış görev grupları (değiştirilemez liste).
  final List<TaskGroup> groups;

  /// Görev ID'sine göre görev haritası (değiştirilemez harita).
  final Map<String, QuestTask> tasksById;

  /// Normalize edilmiş (trim + uppercase) istasyon koduna göre görev haritası
  /// (değiştirilemez harita).
  final Map<String, QuestTask> tasksByStationCode;

  final List<QuestTask> _allTasks;

  Scenario._({
    required this.id,
    required this.title,
    required this.introStory,
    required this.finalRevealStory,
    required List<TaskGroup> groups,
    required Map<String, QuestTask> tasksById,
    required Map<String, QuestTask> tasksByStationCode,
  })  : groups = List<TaskGroup>.unmodifiable(groups),
        tasksById = Map<String, QuestTask>.unmodifiable(tasksById),
        tasksByStationCode =
            Map<String, QuestTask>.unmodifiable(tasksByStationCode),
        _allTasks = List<QuestTask>.unmodifiable(tasksById.values);

  /// Senaryodaki tüm tekil görevlerin değiştirilemez düz listesi.
  List<QuestTask> get allTasks => _allTasks;
}

/// 3 renkli DFS döngü tespiti için düğüm ziyaret durumları.
enum _VisitState {
  unvisited,
  visiting,
  visited,
}

/// GoF Builder Pattern:
/// Senaryoyu adım adım fluent arayüzle oluşturur ve `build()` aşamasında
/// graf bütünlüğü ile tüm alan değişmezlerini doğrular.
class ScenarioBuilder {
  String? _id;
  String? _title;
  String? _introStory;
  String? _finalRevealStory;
  final List<TaskGroup> _groups = [];

  ScenarioBuilder setId(String id) {
    _id = id;
    return this;
  }

  ScenarioBuilder setTitle(String title) {
    _title = title;
    return this;
  }

  ScenarioBuilder setIntroStory(String introStory) {
    _introStory = introStory;
    return this;
  }

  ScenarioBuilder setFinalRevealStory(String finalRevealStory) {
    _finalRevealStory = finalRevealStory;
    return this;
  }

  ScenarioBuilder addGroup(TaskGroup group) {
    _groups.add(group);
    return this;
  }

  /// Tüm kuralları sırayla doğrulayarak değişmez bir [Scenario] örneği üretir.
  /// Herhangi bir kural ihlalinde [ScenarioValidationException] fırlatır.
  Scenario build() {
    // a) Zorunlu üst bilgiler, en az 1 TaskGroup ve en az 1 QuestTask kontrolü
    final id = _id?.trim() ?? '';
    if (id.isEmpty) {
      throw const ScenarioValidationException('Scenario id cannot be empty.');
    }

    final title = _title?.trim() ?? '';
    if (title.isEmpty) {
      throw const ScenarioValidationException(
        'Scenario title cannot be empty.',
      );
    }

    final introStory = _introStory?.trim() ?? '';
    if (introStory.isEmpty) {
      throw const ScenarioValidationException(
        'Scenario introStory cannot be empty.',
      );
    }

    final finalRevealStory = _finalRevealStory?.trim() ?? '';
    if (finalRevealStory.isEmpty) {
      throw const ScenarioValidationException(
        'Scenario finalRevealStory cannot be empty.',
      );
    }

    if (_groups.isEmpty) {
      throw const ScenarioValidationException(
        'Scenario must contain at least one TaskGroup.',
      );
    }

    final flattenedTasks =
        _groups.expand((group) => group.flattenTasks()).toList();
    if (flattenedTasks.isEmpty) {
      throw const ScenarioValidationException(
        'Scenario must contain at least one QuestTask.',
      );
    }

    // b) Yinelenen görev ID'si (task.id) kontrolü
    final tasksById = <String, QuestTask>{};
    for (final task in flattenedTasks) {
      if (tasksById.containsKey(task.id)) {
        throw ScenarioValidationException(
          'Duplicate task id detected: "${task.id}".',
        );
      }
      tasksById[task.id] = task;
    }

    // c) Yinelenen istasyon kodu kontrolü (büyük/küçük harf duyarsız)
    final tasksByStationCode = <String, QuestTask>{};
    for (final task in flattenedTasks) {
      final normalizedCode = task.stationCode.trim().toUpperCase();
      if (tasksByStationCode.containsKey(normalizedCode)) {
        throw ScenarioValidationException(
          'Duplicate station code detected (case-insensitive): '
          '"${task.stationCode}".',
        );
      }
      tasksByStationCode[normalizedCode] = task;
    }

    // d) Bilinmeyen önkoşul referansı ve kendi kendine bağımlılık kontrolü
    for (final task in flattenedTasks) {
      for (final prereqId in task.prerequisites) {
        if (prereqId == task.id) {
          throw ScenarioValidationException(
            'Task "${task.id}" cannot depend on itself as a prerequisite.',
          );
        }
        if (!tasksById.containsKey(prereqId)) {
          throw ScenarioValidationException(
            'Task "${task.id}" references unknown prerequisite "$prereqId".',
          );
        }
      }
    }

    // e) 3 renkli DFS (unvisited/visiting/visited) ile döngüsel bağımlılık kontrolü
    _validateAcyclicPrerequisites(tasksById);

    return Scenario._(
      id: id,
      title: title,
      introStory: introStory,
      finalRevealStory: finalRevealStory,
      groups: _groups,
      tasksById: tasksById,
      tasksByStationCode: tasksByStationCode,
    );
  }

  void _validateAcyclicPrerequisites(Map<String, QuestTask> tasksById) {
    final visitStates = <String, _VisitState>{
      for (final taskId in tasksById.keys) taskId: _VisitState.unvisited,
    };
    final activePath = <String>[];

    void dfs(String taskId) {
      visitStates[taskId] = _VisitState.visiting;
      activePath.add(taskId);

      final task = tasksById[taskId]!;
      for (final prereqId in task.prerequisites) {
        final prereqState = visitStates[prereqId]!;
        if (prereqState == _VisitState.visiting) {
          final cycleStartIndex = activePath.indexOf(prereqId);
          final cycleChain = [
            ...activePath.sublist(cycleStartIndex),
            prereqId,
          ].join(' -> ');
          throw ScenarioValidationException(
            'Cyclic prerequisite dependency detected: $cycleChain.',
          );
        }
        if (prereqState == _VisitState.unvisited) {
          dfs(prereqId);
        }
      }

      activePath.removeLast();
      visitStates[taskId] = _VisitState.visited;
    }

    for (final taskId in tasksById.keys) {
      if (visitStates[taskId] == _VisitState.unvisited) {
        dfs(taskId);
      }
    }
  }
}
