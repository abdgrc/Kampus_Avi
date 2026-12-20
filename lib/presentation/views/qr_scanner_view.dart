import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../domain/patterns/adapter/station_code_adapter.dart';
import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/audio_controller.dart';
import 'task_detail_view.dart';

/// 3. Zorunlu Ekran: QR Tarama ve Elle İstasyon Kodu Girişi.
/// Mobilde `mobile_scanner` ile canlı kamera taraması yapar; masaüstünde veya
/// kamera kullanılamadığında daima erişilebilir elle kod girişi sunar.
class QrScannerView extends StatefulWidget {
  final GameViewModel viewModel;
  final AudioController audioController;
  final String? suggestedStationName;

  const QrScannerView({
    super.key,
    required this.viewModel,
    required this.audioController,
    this.suggestedStationName,
  });

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView> {
  final TextEditingController _manualCodeController = TextEditingController();
  final QrPayloadAdapter _qrLookupAdapter = QrPayloadAdapter();
  final ManualCodeEntryAdapter _manualLookupAdapter = ManualCodeEntryAdapter();

  MobileScannerController? _scannerController;
  bool _isProcessing = false;
  String? _feedbackError;
  bool _torchEnabled = false;

  bool get _isMobileCameraSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    if (_isMobileCameraSupported) {
      _scannerController = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
      );
    }
  }

  @override
  void dispose() {
    _manualCodeController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _submitCode(String rawInput, {required bool isManual}) async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _feedbackError = null;
    });

    final result = await widget.viewModel.submitStationCode(
      rawInput,
      isManual: isManual,
    );

    if (!mounted) return;

    if (!result.isSuccess) {
      await widget.audioController.playError();
      setState(() {
        _feedbackError = result.message;
        _isProcessing = false;
      });
      return;
    }

    // Eşleşen görevi bulup TaskDetailView'a geç
    final scanResult = isManual
        ? _manualLookupAdapter.adapt(rawInput)
        : _qrLookupAdapter.adapt(rawInput);
    final normalized = scanResult.normalizedCode;
    final matchedTask = normalized != null
        ? widget.viewModel.scenario.tasksByStationCode[normalized]
        : null;

    await widget.audioController.playSuccess();

    if (!mounted) return;

    if (matchedTask != null) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TaskDetailView(
            viewModel: widget.viewModel,
            audioController: widget.audioController,
            taskId: matchedTask.id,
          ),
        ),
      );
    } else {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    if (_isProcessing) return;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue != null && rawValue.trim().isNotEmpty) {
        _submitCode(rawValue, isManual: false);
        break;
      }
    }
  }

  Future<void> _toggleTorch() async {
    final controller = _scannerController;
    if (controller == null) return;
    try {
      await controller.toggleTorch();
      if (mounted) {
        setState(() {
          _torchEnabled = !_torchEnabled;
        });
      }
    } catch (_) {
      // Flaş desteklenmiyorsa sessizce yok sayılır.
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İSTASYON QR TARA'),
        actions: [
          if (_isMobileCameraSupported)
            IconButton(
              tooltip: _torchEnabled ? 'Flaşı Kapat' : 'Flaşı Aç',
              icon: Icon(
                _torchEnabled ? Icons.flash_on_sharp : Icons.flash_off_sharp,
                color: _torchEnabled
                    ? PixelColors.inProgress
                    : PixelColors.textSecondary,
              ),
              onPressed: _toggleTorch,
            ),
          ListenableBuilder(
            listenable: widget.audioController,
            builder: (context, _) {
              final muted = widget.audioController.isMuted;
              return IconButton(
                tooltip: muted ? 'Sesi Aç' : 'Sessize Al',
                icon: Icon(
                  muted ? Icons.volume_off : Icons.volume_up,
                  color: muted ? PixelColors.locked : PixelColors.ready,
                ),
                onPressed: widget.audioController.toggleMute,
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.suggestedStationName != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: PixelTheme.pixelPanelDecoration(
                      backgroundColor:
                          PixelColors.ready.withValues(alpha: 0.14),
                      borderColor: PixelColors.ready,
                      hardShadow: false,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_sharp,
                          color: PixelColors.ready,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Hedef İstasyon: ${widget.suggestedStationName}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: PixelColors.dialogueWhite,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Kamera Alanı veya Masaüstü/Kamera Yok Bilgilendirme Kutusu
                Container(
                  height: 250,
                  decoration: PixelTheme.pixelPanelDecoration(
                    backgroundColor: PixelColors.bgDark,
                    borderColor: _isMobileCameraSupported
                        ? PixelColors.ready
                        : PixelColors.inProgress,
                    borderWidth: 2.5,
                  ),
                  child: _isMobileCameraSupported && _scannerController != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            MobileScanner(
                              controller: _scannerController,
                              onDetect: _onBarcodeDetected,
                              errorBuilder: (
                                BuildContext context,
                                MobileScannerException error,
                              ) {
                                return _CameraUnavailableBox(
                                  title: 'KAMERA KULLANILAMIYOR',
                                  message:
                                      'Kamera başlatılamadı (${error.errorCode.name}). '
                                      'Aşağıdaki "ELLE İSTASYON KODU GİR" alanından devam edebilirsin.',
                                );
                              },
                            ),
                            // Piksel hedef çerçevesi
                            IgnorePointer(
                              child: Center(
                                child: Container(
                                  width: 170,
                                  height: 170,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: PixelColors.ready,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : const _CameraUnavailableBox(
                          title: 'KAMERA KULLANILAMIYOR (MASAÜSTÜ MODU)',
                          message:
                              'Windows/masaüstü veya emülatör ortamında kamera taraması devre dışıdır. '
                              'Aşağıdaki elle istasyon kodu girişi QR taramayla birebir aynı doğrulama akışını çalıştırır.',
                        ),
                ),

                const SizedBox(height: 16),

                // Geçersiz / Kilitli Kod Kırmızı Piksel Uyarı Kutusu
                if (_feedbackError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: PixelTheme.pixelPanelDecoration(
                      backgroundColor:
                          PixelColors.error.withValues(alpha: 0.18),
                      borderColor: PixelColors.error,
                      borderWidth: 2.5,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_sharp,
                          color: PixelColors.error,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _feedbackError!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: PixelColors.dialogueWhite,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Her zaman erişilebilir ELLE İSTASYON KODU GİR paneli
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: PixelTheme.pixelPanelDecoration(
                    borderColor: PixelColors.completed,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.keyboard_sharp,
                            color: PixelColors.completed,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'ELLE İSTASYON KODU GİR',
                            style: textTheme.titleMedium?.copyWith(
                              color: PixelColors.dialogueWhite,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'İstasyon tabelasında yazan kodu gir (Örn: IKCU-ST-01).',
                        style: textTheme.bodySmall?.copyWith(
                          color: PixelColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _manualCodeController,
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        enabled: !_isProcessing,
                        decoration: const InputDecoration(
                          labelText: 'İstasyon Kodu',
                          hintText: 'IKCU-ST-01',
                          prefixIcon: Icon(Icons.qr_code_sharp),
                        ),
                        onSubmitted: (value) =>
                            _submitCode(value, isManual: true),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _isProcessing
                            ? null
                            : () => _submitCode(
                                  _manualCodeController.text,
                                  isManual: true,
                                ),
                        icon: _isProcessing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: PixelColors.dialogueBorder,
                                ),
                              )
                            : const Icon(Icons.verified_sharp),
                        label: Text(
                          _isProcessing ? 'DOĞRULANIYOR...' : 'KODU DOĞRULA',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraUnavailableBox extends StatelessWidget {
  final String title;
  final String message;

  const _CameraUnavailableBox({
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.videocam_off_sharp,
            color: PixelColors.inProgress,
            size: 42,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              color: PixelColors.inProgress,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: PixelColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
