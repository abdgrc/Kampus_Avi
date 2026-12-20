import '../../entities/quest_task.dart';

/// GoF Composite Pattern - Component (Bileşen) Arayüzü.
/// Hem tekil görevler (TaskLeaf) hem de görev grupları (TaskGroup)
/// bu ortak sözleşme üzerinden yönetilir.
abstract class QuestComponent {
  String get id;
  String get title;

  /// Bu bileşenin altındaki toplam tekil görev sayısı.
  int totalTaskCount();

  /// Verilen tamamlanmış görev ID kümesine göre tamamlanan görev sayısı.
  int completedTaskCount(Set<String> completedTaskIds);

  /// Tamamlanma yüzdesini (0.0 - 100.0) alt bileşenlerden dinamik hesaplar.
  double completionPercentage(Set<String> completedTaskIds) {
    final total = totalTaskCount();
    if (total == 0) return 0.0;
    return (completedTaskCount(completedTaskIds) / total) * 100.0;
  }

  /// Bu bileşenin kapsadığı tüm tekil görevleri düz liste olarak döndürür.
  List<QuestTask> flattenTasks();
}

/// GoF Composite Pattern - Leaf (Yaprak).
/// Tek bir istasyon görevini temsil eder.
class TaskLeaf extends QuestComponent {
  final QuestTask task;

  TaskLeaf(this.task);

  @override
  String get id => task.id;

  @override
  String get title => task.title;

  @override
  int totalTaskCount() => 1;

  @override
  int completedTaskCount(Set<String> completedTaskIds) {
    return completedTaskIds.contains(task.id) ? 1 : 0;
  }

  @override
  List<QuestTask> flattenTasks() => [task];
}

/// GoF Composite Pattern - Composite (Grup).
/// Adlandırılmış görev gruplarını (ve gerekirse iç içe alt grupları) tutar.
/// Grup üyeliği kesinlikle örtük bir önkoşul bağımlılığı oluşturmaz.
class TaskGroup extends QuestComponent {
  @override
  final String id;

  @override
  final String title;

  final List<QuestComponent> _children;

  TaskGroup({
    required this.id,
    required this.title,
    required List<QuestComponent> children,
  }) : _children = List.unmodifiable(children) {
    if (id.trim().isEmpty) {
      throw ArgumentError('TaskGroup id cannot be empty.');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError('TaskGroup title cannot be empty.');
    }
  }

  List<QuestComponent> get children => _children;

  @override
  int totalTaskCount() {
    return _children.fold(0, (sum, child) => sum + child.totalTaskCount());
  }

  @override
  int completedTaskCount(Set<String> completedTaskIds) {
    return _children.fold(
      0,
      (sum, child) => sum + child.completedTaskCount(completedTaskIds),
    );
  }

  @override
  List<QuestTask> flattenTasks() {
    return _children.expand((child) => child.flattenTasks()).toList();
  }
}
