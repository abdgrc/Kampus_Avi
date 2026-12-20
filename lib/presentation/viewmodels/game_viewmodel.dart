import 'package:flutter/foundation.dart';

import '../../domain/entities/game_session.dart';
import '../../domain/patterns/adapter/station_code_adapter.dart';
import '../../domain/patterns/builder/scenario_builder.dart';
import '../../domain/patterns/observer/game_event.dart';
import '../../domain/patterns/state/task_state.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../../domain/services/game_engine_service.dart';

/// MVVM ViewModel ve GoF Observer Dinleyicisi (`GameEventListener`).
/// UI katmanını domain servisleri ve kalıcılık akışına bağlar;
/// olaylardan yalnızca arayüz durumunu ve banner mesajlarını günceller,
/// asla bağımsız puan eklemez.
class GameViewModel extends ChangeNotifier implements GameEventListener {
  final Scenario scenario;
  final GameEngineService engineService;
  final GameSessionRepository repository;
  final GameEventPublisher eventPublisher;
  final QrPayloadAdapter _qrAdapter;
  final ManualCodeEntryAdapter _manualAdapter;

  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;
  String? _lastBannerMessage;
  GameSession? _activeSession;
  List<GameSession> _sessionHistory = const [];
  List<String> _lastUnlockedTaskIds = const [];
  String? _lastDynamicGuidance;
  bool _pendingFinalReveal = false;

  GameViewModel({
    required this.scenario,
    required this.engineService,
    required this.repository,
    required this.eventPublisher,
    QrPayloadAdapter? qrAdapter,
    ManualCodeEntryAdapter? manualAdapter,
  })  : _qrAdapter = qrAdapter ?? QrPayloadAdapter(),
        _manualAdapter = manualAdapter ?? ManualCodeEntryAdapter() {
    eventPublisher.subscribe(this);
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get lastBannerMessage => _lastBannerMessage;
  GameSession? get activeSession => _activeSession;
  List<GameSession> get sessionHistory => List.unmodifiable(_sessionHistory);
  List<String> get lastUnlockedTaskIds =>
      List.unmodifiable(_lastUnlockedTaskIds);
  String? get lastDynamicGuidance => _lastDynamicGuidance;
  bool get pendingFinalReveal => _pendingFinalReveal;

  bool get hasActiveSession =>
      _activeSession != null && _activeSession!.isActive;

  /// Aktif oturumu ve tüm oturum geçmişini kalıcı depodan yükler.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      _activeSession = await engineService.resumeActiveSession();
      _sessionHistory = await repository.getSessionHistory(scenario);
    } catch (e) {
      _errorMessage = 'Oturum verileri yüklenirken hata oluştu: $e';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Mevcut aktif oturumu arşivleyip sıfırdan yeni bir oyun oturumu başlatır.
  Future<void> startNewGame() async {
    _isLoading = true;
    _errorMessage = null;
    _lastBannerMessage = null;
    _lastUnlockedTaskIds = const [];
    _lastDynamicGuidance = null;
    _pendingFinalReveal = false;
    _safeNotify();

    try {
      _activeSession = await engineService.startNewSession();
      _sessionHistory = await repository.getSessionHistory(scenario);
      _lastBannerMessage = 'Yeni macera başlatıldı: ${scenario.title}';
    } catch (e) {
      _errorMessage = 'Yeni oyun başlatılamadı: $e';
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Kamera QR taraması veya elle girilen istasyon kodunu ilgili Adapter ile işler.
  Future<TaskActionResult> submitStationCode(
    String rawInput, {
    required bool isManual,
  }) async {
    final session = _activeSession;
    if (session == null) {
      const result = TaskActionResult(
        isSuccess: false,
        message: 'Aktif bir oyun oturumu bulunamadı.',
      );
      _errorMessage = result.message;
      _lastBannerMessage = result.message;
      _safeNotify();
      return result;
    }

    try {
      final adapter = isManual ? _manualAdapter : _qrAdapter;
      final result = await engineService.processStationInput(
        session: session,
        rawInput: rawInput,
        adapter: adapter,
      );

      if (!result.isSuccess) {
        _errorMessage = result.message;
        _lastBannerMessage = result.message;
      } else {
        _errorMessage = null;
        if (!result.stateChanged) {
          _lastBannerMessage = result.message;
        }
      }

      _safeNotify();
      return result;
    } catch (e) {
      final result = TaskActionResult(
        isSuccess: false,
        message: 'İstasyon kodu işlenirken hata oluştu: $e',
      );
      _errorMessage = result.message;
      _lastBannerMessage = result.message;
      _safeNotify();
      return result;
    }
  }

  /// Görev için ipucu ister (aynı ipucunda ek ceza uygulanmaz).
  Future<TaskActionResult> requestHint(String taskId, int hintIndex) async {
    final session = _activeSession;
    if (session == null) {
      const result = TaskActionResult(
        isSuccess: false,
        message: 'Aktif bir oyun oturumu bulunamadı.',
      );
      _errorMessage = result.message;
      _safeNotify();
      return result;
    }

    try {
      final result = await engineService.requestHint(
        session: session,
        taskId: taskId,
        hintIndex: hintIndex,
      );

      if (!result.isSuccess) {
        _errorMessage = result.message;
        _lastBannerMessage = result.message;
      } else {
        _errorMessage = null;
        if (!result.stateChanged) {
          _lastBannerMessage = result.message;
        }
      }

      _safeNotify();
      return result;
    } catch (e) {
      final result = TaskActionResult(
        isSuccess: false,
        message: 'İpucu alınırken hata oluştu: $e',
      );
      _errorMessage = result.message;
      _safeNotify();
      return result;
    }
  }

  /// Görev cevabını domain motoruna gönderir ve geçmişi senkron tutar.
  Future<TaskActionResult> submitAnswer(String taskId, String rawAnswer) async {
    final session = _activeSession;
    if (session == null) {
      const result = TaskActionResult(
        isSuccess: false,
        message: 'Aktif bir oyun oturumu bulunamadı.',
      );
      _errorMessage = result.message;
      _safeNotify();
      return result;
    }

    try {
      final result = await engineService.submitAnswer(
        session: session,
        taskId: taskId,
        rawAnswer: rawAnswer,
      );

      if (!result.isSuccess) {
        _errorMessage = result.message;
        if (!result.stateChanged) {
          _lastBannerMessage = result.message;
        }
      } else {
        _errorMessage = null;
        if (session.isCompleted) {
          _sessionHistory = await repository.getSessionHistory(scenario);
        }
      }

      _safeNotify();
      return result;
    } catch (e) {
      final result = TaskActionResult(
        isSuccess: false,
        message: 'Cevap kaydedilirken hata oluştu: $e',
      );
      _errorMessage = result.message;
      _safeNotify();
      return result;
    }
  }

  /// Banner ve hata mesajlarını arayüz tarafından temizlemek için kullanılır.
  void clearMessages() {
    _errorMessage = null;
    _lastBannerMessage = null;
    _safeNotify();
  }

  /// Final aydınlanma ekranı açıldıktan sonra tetikleyici bayrağı sıfırlar.
  void acknowledgeFinalReveal() {
    if (!_pendingFinalReveal) return;
    _pendingFinalReveal = false;
    _safeNotify();
  }

  @override
  void onGameEvent(GameEvent event) {
    if (event is TaskStartedEvent) {
      _errorMessage = null;
      _lastBannerMessage = '${event.stationName} istasyonu açıldı!';
    } else if (event is HintUsedEvent) {
      _errorMessage = null;
      _lastBannerMessage = 'İpucu açıldı (-10 puan).';
    } else if (event is WrongAnswerEvent) {
      final msg =
          'Yanlış cevap (-5 puan). Bu görevdeki yanlış deneme: ${event.wrongAttempts}.';
      _errorMessage = msg;
      _lastBannerMessage = msg;
    } else if (event is TaskCompletedEvent) {
      _errorMessage = null;
      _lastUnlockedTaskIds = List<String>.from(event.unlockedTaskIds);
      _lastDynamicGuidance = event.nextGuidance;
      _lastBannerMessage =
          '${event.stationName} tamamlandı! (+${event.earnedScore} puan)';
    } else if (event is ScenarioCompletedEvent) {
      _errorMessage = null;
      _pendingFinalReveal = true;
      _lastBannerMessage =
          '${event.scenarioTitle} tamamlandı! Toplam Puan: ${event.totalScore}';
    }

    _safeNotify();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    eventPublisher.unsubscribe(this);
    super.dispose();
  }
}
