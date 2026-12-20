import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Retro atmosfer ses efektlerini yöneten basit ses denetleyicisi.
/// - `isMuted` durumu ve `toggleMute()` metodu AppBar'daki Sessize Al butonu için sunulur.
/// - `assets/audio/` altında ses dosyası bulunmasa veya platform desteklemese bile
///   hataları sessizce yakalar ve uygulamayı asla çökertmez.
class AudioController extends ChangeNotifier {
  static const String thunderAsset = 'audio/thunder.mp3';
  static const String successAsset = 'audio/success.mp3';
  static const String errorAsset = 'audio/error.mp3';
  static const String typewriterTickAsset = 'audio/typewriter_tick.mp3';

  AudioPlayer? _sfxPlayer;
  AudioPlayer? _tickPlayer;
  bool _isMuted;
  bool _isDisposed = false;
  DateTime? _lastTickAt;

  AudioController({bool initiallyMuted = false}) : _isMuted = initiallyMuted;

  bool get isMuted => _isMuted;

  /// Sesi açar/kapatır ve dinleyen arayüzleri günceller.
  void toggleMute() {
    setMuted(!_isMuted);
  }

  void setMuted(bool muted) {
    if (_isMuted == muted) return;
    _isMuted = muted;

    if (_isMuted) {
      _stopSafely(_sfxPlayer);
      _stopSafely(_tickPlayer);
    }

    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Şimşek / gök gürültüsü efektini çalar.
  Future<void> playThunder() {
    return _playSfx(thunderAsset, volume: 0.75);
  }

  /// Görev tamamlama / doğru cevap efektini çalar.
  Future<void> playSuccess() {
    return _playSfx(successAsset, volume: 0.8);
  }

  /// Yanlış cevap / geçersiz QR hata efektini çalar.
  Future<void> playError() {
    return _playSfx(errorAsset, volume: 0.7);
  }

  /// Daktilo harf akışı tıklama sesini aşırı yüklenmeyi önleyerek çalar.
  Future<void> playTypewriterTick() async {
    if (_isMuted || _isDisposed) return;

    final now = DateTime.now();
    if (_lastTickAt != null &&
        now.difference(_lastTickAt!) < const Duration(milliseconds: 65)) {
      return;
    }
    _lastTickAt = now;

    try {
      _tickPlayer ??= AudioPlayer();
      await _tickPlayer!.setVolume(0.35);
      await _tickPlayer!.play(AssetSource(typewriterTickAsset));
    } catch (_) {
      // Ses dosyası veya platform desteği yoksa sessizce yok sayılır.
    }
  }

  Future<void> _playSfx(String assetPath, {required double volume}) async {
    if (_isMuted || _isDisposed) return;

    try {
      _sfxPlayer ??= AudioPlayer();
      await _sfxPlayer!.stop();
      await _sfxPlayer!.setVolume(volume);
      await _sfxPlayer!.play(AssetSource(assetPath));
    } catch (_) {
      // Ses dosyası veya platform desteği yoksa sessizce yok sayılır.
    }
  }

  void _stopSafely(AudioPlayer? player) {
    if (player == null) return;
    try {
      player.stop().catchError((_) {});
    } catch (_) {
      // Yok sayılır.
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    try {
      _sfxPlayer?.dispose().catchError((_) {});
    } catch (_) {}
    try {
      _tickPlayer?.dispose().catchError((_) {});
    } catch (_) {}
    super.dispose();
  }
}
