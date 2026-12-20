/// İstasyon kodunun hangi giriş kanalından geldiğini belirtir.
enum StationCodeSource {
  qrCamera,
  manualEntry,
}

/// Uyarlanmış ve normalize edilmiş istasyon tarama sonucu.
class StationScanResult {
  final bool isValidFormat;
  final String? normalizedCode;
  final StationCodeSource source;
  final String? errorMessage;

  const StationScanResult._({
    required this.isValidFormat,
    required this.source,
    this.normalizedCode,
    this.errorMessage,
  });

  factory StationScanResult.valid({
    required String normalizedCode,
    required StationCodeSource source,
  }) {
    return StationScanResult._(
      isValidFormat: true,
      normalizedCode: normalizedCode,
      source: source,
    );
  }

  factory StationScanResult.invalid({
    required StationCodeSource source,
    required String errorMessage,
  }) {
    return StationScanResult._(
      isValidFormat: false,
      source: source,
      errorMessage: errorMessage,
    );
  }
}

/// GoF Adapter Pattern - Target (Hedef) Arayüzü.
/// Tüm giriş yöntemleri (QR kamera kütüphanesi, elle giriş vb.)
/// bu ortak sözleşme üzerinden domain katmanına bağlanır.
abstract class StationCodeInputAdapter {
  StationCodeSource get source;
  StationScanResult adapt(String? rawInput);
}

/// İstasyon kodu biçim kuralı: yalnızca harf, rakam ve tire (en az 3 karakter).
final RegExp _stationCodePattern = RegExp(r'^[A-Z0-9][A-Z0-9\-]{2,31}$');

/// Kamera QR tarayıcı çıktısını domain sözleşmesine uyarlayan Adapter.
/// Örnek desteklenen formatlar:
/// - "IKCU-ST-01"
/// - "QR: IKCU-ST-01"
/// - "campusquest://station/IKCU-ST-01"
class QrPayloadAdapter implements StationCodeInputAdapter {
  @override
  StationCodeSource get source => StationCodeSource.qrCamera;

  @override
  StationScanResult adapt(String? rawInput) {
    if (rawInput == null || rawInput.trim().isEmpty) {
      return StationScanResult.invalid(
        source: source,
        errorMessage: 'Boş veya okunamayan QR kodu.',
      );
    }

    var payload = rawInput.trim();

    if (payload.toLowerCase().startsWith('campusquest://station/')) {
      payload = payload.substring('campusquest://station/'.length).trim();
    } else if (payload.toUpperCase().startsWith('QR:')) {
      payload = payload.substring(3).trim();
    }

    final normalized = payload.toUpperCase();
    if (!_stationCodePattern.hasMatch(normalized)) {
      return StationScanResult.invalid(
        source: source,
        errorMessage: 'Geçersiz veya hatalı biçimlendirilmiş QR kodu.',
      );
    }

    return StationScanResult.valid(
      normalizedCode: normalized,
      source: source,
    );
  }
}

/// Elle istasyon kodu girişini (Windows/emülatör veya kamerasız mod)
/// QR taramayla birebir aynı domain akışına uyarlayan Adapter.
class ManualCodeEntryAdapter implements StationCodeInputAdapter {
  @override
  StationCodeSource get source => StationCodeSource.manualEntry;

  @override
  StationScanResult adapt(String? rawInput) {
    if (rawInput == null || rawInput.trim().isEmpty) {
      return StationScanResult.invalid(
        source: source,
        errorMessage: 'Lütfen bir istasyon kodu girin.',
      );
    }

    final normalized = rawInput.trim().toUpperCase();
    if (!_stationCodePattern.hasMatch(normalized)) {
      return StationScanResult.invalid(
        source: source,
        errorMessage: 'Geçersiz istasyon kodu biçimi (Örn: IKCU-ST-01).',
      );
    }

    return StationScanResult.valid(
      normalizedCode: normalized,
      source: source,
    );
  }
}
