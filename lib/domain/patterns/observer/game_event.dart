/// GoF Observer Pattern - Temel Oyun Olayı (Event).
/// Tüm olaylar değiştirilemez (immutable) olarak taşınır.
abstract class GameEvent {
  final String sessionId;
  final DateTime timestamp;

  GameEvent({
    required this.sessionId,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Bir istasyon QR kodu başarıyla taranıp görev başlatıldığında yayımlanır.
class TaskStartedEvent extends GameEvent {
  final String taskId;
  final String stationName;

  TaskStartedEvent({
    required super.sessionId,
    required this.taskId,
    required this.stationName,
    super.timestamp,
  });
}

/// Yeni bir ipucu ilk kez açıldığında yayımlanır.
class HintUsedEvent extends GameEvent {
  final String taskId;
  final int hintIndex;
  final String hintText;

  HintUsedEvent({
    required super.sessionId,
    required this.taskId,
    required this.hintIndex,
    required this.hintText,
    super.timestamp,
  });
}

/// Yanlış bir cevap gönderildiğinde yayımlanır.
class WrongAnswerEvent extends GameEvent {
  final String taskId;
  final int wrongAttempts;

  WrongAnswerEvent({
    required super.sessionId,
    required this.taskId,
    required this.wrongAttempts,
    super.timestamp,
  });
}

/// Bir görev başarıyla tamamlanıp kalıcı olarak kaydedildikten SONRA yayımlanır.
/// Dinleyiciler arayüzü ve ipucu günlüğünü yeniler; asla bağımsız puan eklemez.
class TaskCompletedEvent extends GameEvent {
  final String taskId;
  final String stationName;
  final int earnedScore;
  final String discoveredClue;
  final String nextGuidance;
  final List<String> unlockedTaskIds;

  TaskCompletedEvent({
    required super.sessionId,
    required this.taskId,
    required this.stationName,
    required this.earnedScore,
    required this.discoveredClue,
    required this.nextGuidance,
    required List<String> unlockedTaskIds,
    super.timestamp,
  }) : unlockedTaskIds = List.unmodifiable(unlockedTaskIds);
}

/// Senaryodaki tüm görevler tamamlandığında yayımlanır.
class ScenarioCompletedEvent extends GameEvent {
  final String scenarioTitle;
  final int totalScore;

  ScenarioCompletedEvent({
    required super.sessionId,
    required this.scenarioTitle,
    required this.totalScore,
    super.timestamp,
  });
}

/// GoF Observer Pattern - Observer (Dinleyici) Arayüzü.
abstract class GameEventListener {
  void onGameEvent(GameEvent event);
}

/// GoF Observer Pattern - Subject (Yayıncı).
/// Dinleyicileri yönetir ve oyun olaylarını tüm abonelere iletir.
class GameEventPublisher {
  final List<GameEventListener> _listeners = [];

  int get listenerCount => _listeners.length;

  void subscribe(GameEventListener listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  void unsubscribe(GameEventListener listener) {
    _listeners.remove(listener);
  }

  void publish(GameEvent event) {
    // Olay işlenirken bir dinleyici abonelikten çıkarsa hata oluşmaması için kopya üzerinden dönülür.
    for (final listener in List<GameEventListener>.of(_listeners)) {
      listener.onGameEvent(event);
    }
  }
}
