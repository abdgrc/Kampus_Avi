import 'dart:math';

import '../../entities/quest_task.dart';

/// Bir görev aksiyonunun (tarama, ipucu, cevap gönderme) sonucunu taşır.
class TaskActionResult {
  final bool isSuccess;
  final String message;
  final bool stateChanged;
  final bool scoreAwarded;
  final String? revealedHint;

  const TaskActionResult({
    required this.isSuccess,
    required this.message,
    this.stateChanged = false,
    this.scoreAwarded = false,
    this.revealedHint,
  });
}

/// GoF State Pattern - Context (Bağlam).
/// Bir oyun oturumu içindeki tek bir görevin çalışma zamanı durumunu,
/// yanlış deneme sayısını, açılan ipuçlarını ve puanını yönetir.
class TaskProgressContext {
  final QuestTask task;
  TaskState _state;
  int _wrongAttempts;
  final Set<int> _usedHintIndices;
  int _earnedScore;

  TaskProgressContext({
    required this.task,
    TaskState? initialState,
    int wrongAttempts = 0,
    Set<int>? usedHintIndices,
    int earnedScore = 0,
  })  : _state = initialState ??
            (task.prerequisites.isEmpty ? const ReadyState() : const LockedState()),
        _wrongAttempts = wrongAttempts,
        _usedHintIndices = Set<int>.from(usedHintIndices ?? {}),
        _earnedScore = earnedScore;

  TaskState get state => _state;
  TaskStatus get status => _state.status;
  int get wrongAttempts => _wrongAttempts;
  Set<int> get usedHintIndices => Set.unmodifiable(_usedHintIndices);
  int get distinctHintsUsed => _usedHintIndices.length;
  int get earnedScore => _earnedScore;

  /// Bireysel proje puanlama formülü: max(0, 100 - 10H - 5W)
  int calculateCurrentScore() {
    return max(0, 100 - (10 * distinctHintsUsed) - (5 * _wrongAttempts));
  }

  /// İç durum geçişleri (sadece TaskState sınıfları tarafından kullanılır).
  void transitionTo(TaskState nextState) {
    _state = nextState;
  }

  void incrementWrongAttempts() {
    _wrongAttempts += 1;
  }

  /// İpucunu ilk kez açıyorsa true, zaten açıksa false döner (ceza tekrarlanmaz).
  bool recordHintUsage(int hintIndex) {
    return _usedHintIndices.add(hintIndex);
  }

  void awardScore(int score) {
    _earnedScore = score;
  }

  // --- Dışarıya açık aksiyonlar (mevcut duruma delege edilir) ---

  bool checkPrerequisites(Set<String> completedTaskIds) {
    return _state.onCheckPrerequisites(this, completedTaskIds);
  }

  TaskActionResult scanStation() {
    return _state.onScan(this);
  }

  TaskActionResult requestHint(int hintIndex) {
    return _state.onRequestHint(this, hintIndex);
  }

  TaskActionResult submitAnswer(String rawAnswer) {
    return _state.onSubmitAnswer(this, rawAnswer);
  }
}

/// GoF State Pattern - State (Durum) Arayüzü.
abstract class TaskState {
  const TaskState();

  TaskStatus get status;

  bool onCheckPrerequisites(
    TaskProgressContext context,
    Set<String> completedTaskIds,
  ) =>
      false;

  TaskActionResult onScan(TaskProgressContext context);
  TaskActionResult onRequestHint(TaskProgressContext context, int hintIndex);
  TaskActionResult onSubmitAnswer(TaskProgressContext context, String rawAnswer);

  /// Veritabanından geri yüklerken TaskStatus enum'undan ilgili State nesnesini üretir.
  static TaskState fromStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.locked:
        return const LockedState();
      case TaskStatus.ready:
        return const ReadyState();
      case TaskStatus.inProgress:
        return const InProgressState();
      case TaskStatus.completed:
        return const CompletedState();
    }
  }
}

/// 1. Kilitli Durum: Önkoşullar tamamlanmadan başlatılamaz ve cevaplanamaz.
class LockedState extends TaskState {
  const LockedState();

  @override
  TaskStatus get status => TaskStatus.locked;

  @override
  bool onCheckPrerequisites(
    TaskProgressContext context,
    Set<String> completedTaskIds,
  ) {
    final allMet = context.task.prerequisites.every(completedTaskIds.contains);
    if (allMet) {
      context.transitionTo(const ReadyState());
      return true;
    }
    return false;
  }

  @override
  TaskActionResult onScan(TaskProgressContext context) {
    final missing = context.task.prerequisites.join(', ');
    return TaskActionResult(
      isSuccess: false,
      message: 'Bu görev kilitli. Önce şu görevleri tamamlamalısın: $missing',
    );
  }

  @override
  TaskActionResult onRequestHint(TaskProgressContext context, int hintIndex) {
    return const TaskActionResult(
      isSuccess: false,
      message: 'Kilitli bir görev için ipucu alınamaz.',
    );
  }

  @override
  TaskActionResult onSubmitAnswer(TaskProgressContext context, String rawAnswer) {
    return const TaskActionResult(
      isSuccess: false,
      message: 'Kilitli bir göreve cevap gönderilemez.',
    );
  }
}

/// 2. Hazır Durum: Önkoşullar sağlanmıştır; geçerli QR taraması görevi başlatır.
class ReadyState extends TaskState {
  const ReadyState();

  @override
  TaskStatus get status => TaskStatus.ready;

  @override
  TaskActionResult onScan(TaskProgressContext context) {
    context.transitionTo(const InProgressState());
    return TaskActionResult(
      isSuccess: true,
      message: '${context.task.stationName} istasyonu açıldı! Görev başladı.',
      stateChanged: true,
    );
  }

  @override
  TaskActionResult onRequestHint(TaskProgressContext context, int hintIndex) {
    return const TaskActionResult(
      isSuccess: false,
      message: 'İpucu almak için önce istasyon QR kodunu taratmalısın.',
    );
  }

  @override
  TaskActionResult onSubmitAnswer(TaskProgressContext context, String rawAnswer) {
    return const TaskActionResult(
      isSuccess: false,
      message: 'Cevap göndermek için önce istasyon QR kodunu taratmalısın.',
    );
  }
}

/// 3. Devam Ediyor Durumu: Cevaplar ve ipucu istekleri kabul edilir.
class InProgressState extends TaskState {
  const InProgressState();

  @override
  TaskStatus get status => TaskStatus.inProgress;

  @override
  TaskActionResult onScan(TaskProgressContext context) {
    return TaskActionResult(
      isSuccess: true,
      message: '${context.task.stationName} görevi zaten devam ediyor.',
      stateChanged: false,
    );
  }

  @override
  TaskActionResult onRequestHint(TaskProgressContext context, int hintIndex) {
    final hints = context.task.hints;
    if (hintIndex < 0 || hintIndex >= hints.length) {
      return const TaskActionResult(
        isSuccess: false,
        message: 'Geçersiz ipucu numarası.',
      );
    }

    final isFirstTime = context.recordHintUsage(hintIndex);
    final hintText = hints[hintIndex];

    return TaskActionResult(
      isSuccess: true,
      message: isFirstTime
          ? 'İpucu açıldı (-10 puan).'
          : 'Bu ipucu daha önce açılmıştı (ek ceza uygulanmadı).',
      stateChanged: isFirstTime,
      revealedHint: hintText,
    );
  }

  @override
  TaskActionResult onSubmitAnswer(TaskProgressContext context, String rawAnswer) {
    if (context.task.validateAnswer(rawAnswer)) {
      final score = context.calculateCurrentScore();
      context.awardScore(score);
      context.transitionTo(const CompletedState());
      return TaskActionResult(
        isSuccess: true,
        message: 'Doğru cevap! +$score puan kazandın.',
        stateChanged: true,
        scoreAwarded: true,
      );
    } else {
      context.incrementWrongAttempts();
      return const TaskActionResult(
        isSuccess: false,
        message: 'Yanlış cevap (-5 puan). Hikâyedeki ipuçlarını tekrar incele.',
        stateChanged: true,
      );
    }
  }
}

/// 4. Tamamlandı Durumu: Sonuç gösterilir, yinelenen ödüller reddedilir.
class CompletedState extends TaskState {
  const CompletedState();

  @override
  TaskStatus get status => TaskStatus.completed;

  @override
  TaskActionResult onScan(TaskProgressContext context) {
    return TaskActionResult(
      isSuccess: true,
      message:
          '${context.task.stationName} görevi zaten tamamlandı (Kazanılan: ${context.earnedScore} puan).',
      stateChanged: false,
      scoreAwarded: false,
    );
  }

  @override
  TaskActionResult onRequestHint(TaskProgressContext context, int hintIndex) {
    if (context.usedHintIndices.contains(hintIndex) &&
        hintIndex >= 0 &&
        hintIndex < context.task.hints.length) {
      return TaskActionResult(
        isSuccess: true,
        message: 'Daha önce açılan ipucu gösteriliyor.',
        revealedHint: context.task.hints[hintIndex],
      );
    }
    return const TaskActionResult(
      isSuccess: false,
      message: 'Tamamlanmış bir görev için yeni ipucu açılamaz.',
    );
  }

  @override
  TaskActionResult onSubmitAnswer(TaskProgressContext context, String rawAnswer) {
    return const TaskActionResult(
      isSuccess: false,
      message: 'Bu görev zaten tamamlandı. Tekrar puan kazanılamaz.',
      stateChanged: false,
      scoreAwarded: false,
    );
  }
}
