import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/pixel_theme.dart';

/// Kasvetli gece kampüsü arka planı + CustomPainter ile çizilmiş piksel-art
/// gölgeli kötü rektör silueti, parlayan gözler ve yağmur çizgileri.
/// Harici görsel dosyası eksikliğinde asla çökmez.
class AtmosphericBackdrop extends StatefulWidget {
  final Widget? child;
  final bool showRectorSilhouette;
  final bool showRain;
  final double rectorOpacity;

  const AtmosphericBackdrop({
    super.key,
    this.child,
    this.showRectorSilhouette = true,
    this.showRain = true,
    this.rectorOpacity = 0.85,
  });

  @override
  State<AtmosphericBackdrop> createState() => _AtmosphericBackdropState();
}

class _AtmosphericBackdropState extends State<AtmosphericBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              return CustomPaint(
                painter: _GloomyCampusPainter(
                  progress: _ambientController.value,
                  showRectorSilhouette: widget.showRectorSilhouette,
                  showRain: widget.showRain,
                  rectorOpacity: widget.rectorOpacity,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _GloomyCampusPainter extends CustomPainter {
  final double progress;
  final bool showRectorSilhouette;
  final bool showRain;
  final double rectorOpacity;

  const _GloomyCampusPainter({
    required this.progress,
    required this.showRectorSilhouette,
    required this.showRain,
    required this.rectorOpacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Kasvetli gece gökyüzü arka planı
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF05080D),
          PixelColors.bgDark,
          PixelColors.surface,
        ],
        stops: [0.0, 0.58, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyPaint);

    // 2. Uzak kampüs silueti (piksel blok binalar ve loş pencereler)
    _paintCampusSkyline(canvas, size);

    // 3. Gölgeli kötü rektör silueti ve parlayan gözler
    if (showRectorSilhouette) {
      _paintRectorSilhouette(canvas, size);
    }

    // 4. Yağmur çizgileri
    if (showRain) {
      _paintRain(canvas, size);
    }

    // 5. İnce retro tarama çizgileri (scanlines)
    _paintScanlines(canvas, size);
  }

  void _paintCampusSkyline(Canvas canvas, Size size) {
    final buildingPaint = Paint()..color = const Color(0xFF0A0F16);
    final windowGlowPaint = Paint()
      ..color = PixelColors.inProgress.withValues(alpha: 0.16);
    final groundY = size.height;

    final buildings = <Rect>[
      Rect.fromLTWH(0, groundY * 0.72, size.width * 0.22, groundY * 0.28),
      Rect.fromLTWH(
        size.width * 0.18,
        groundY * 0.64,
        size.width * 0.16,
        groundY * 0.36,
      ),
      Rect.fromLTWH(
        size.width * 0.68,
        groundY * 0.66,
        size.width * 0.18,
        groundY * 0.34,
      ),
      Rect.fromLTWH(
        size.width * 0.84,
        groundY * 0.74,
        size.width * 0.18,
        groundY * 0.26,
      ),
    ];

    for (final rect in buildings) {
      canvas.drawRect(rect, buildingPaint);

      // Piksel pencere noktaları
      const cell = 12.0;
      for (var x = rect.left + 8; x < rect.right - 10; x += cell * 1.6) {
        for (var y = rect.top + 12; y < rect.bottom - 18; y += cell * 1.8) {
          final hash = ((x.toInt() * 31 + y.toInt() * 17) % 7);
          if (hash == 0 || hash == 3) {
            canvas.drawRect(Rect.fromLTWH(x, y, 5, 7), windowGlowPaint);
          }
        }
      }
    }
  }

  void _paintRectorSilhouette(Canvas canvas, Size size) {
    final pixel = (size.shortestSide / 60).clamp(4.0, 9.0);
    final centerX = size.width * 0.5;
    final topY = size.height * 0.14;

    // Arka soğuk gizem halesi
    final auraRadius = pixel * 22;
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          PixelColors.completed.withValues(alpha: 0.12 * rectorOpacity),
          PixelColors.error.withValues(alpha: 0.06 * rectorOpacity),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(centerX, topY + pixel * 12),
          radius: auraRadius,
        ),
      );
    canvas.drawCircle(
      Offset(centerX, topY + pixel * 12),
      auraRadius,
      auraPaint,
    );

    final silhouettePaint = Paint()
      ..color = const Color(0xFF05070B).withValues(alpha: rectorOpacity);
    final rimPaint = Paint()
      ..color = PixelColors.completed.withValues(alpha: 0.22 * rectorOpacity);

    void drawPixelBlock(int gx, int gy, int gw, int gh, Paint paint) {
      canvas.drawRect(
        Rect.fromLTWH(
          centerX + gx * pixel,
          topY + gy * pixel,
          gw * pixel,
          gh * pixel,
        ),
        paint,
      );
    }

    // Dış kontur / hafif ay ışığı kenarı
    drawPixelBlock(-5, 0, 10, 1, rimPaint);
    drawPixelBlock(-12, 12, 24, 1, rimPaint);

    // Koyu şapka / başlık & baş silueti
    drawPixelBlock(-5, 1, 10, 2, silhouettePaint);
    drawPixelBlock(-7, 3, 14, 1, silhouettePaint);
    drawPixelBlock(-4, 4, 8, 6, silhouettePaint);

    // Yüksek yakalı pelerin & geniş omuzlar
    drawPixelBlock(-7, 9, 3, 4, silhouettePaint);
    drawPixelBlock(4, 9, 3, 4, silhouettePaint);
    drawPixelBlock(-5, 10, 10, 3, silhouettePaint);
    drawPixelBlock(-12, 13, 24, 4, silhouettePaint);
    drawPixelBlock(-14, 17, 28, 12, silhouettePaint);
    drawPixelBlock(-16, 29, 32, 14, silhouettePaint);

    // Nabız gibi parlayan piksel gözler
    final eyePulse = 0.65 + 0.35 * math.sin(progress * math.pi * 2);
    final eyeGlowPaint = Paint()
      ..color = PixelColors.error.withValues(alpha: 0.40 * eyePulse * rectorOpacity);
    final eyeCorePaint = Paint()
      ..color = const Color(0xFFFF8A80).withValues(alpha: eyePulse * rectorOpacity);

    // Sol göz
    drawPixelBlock(-3, 6, 2, 2, eyeGlowPaint);
    drawPixelBlock(-2, 6, 1, 1, eyeCorePaint);

    // Sağ göz
    drawPixelBlock(1, 6, 2, 2, eyeGlowPaint);
    drawPixelBlock(1, 6, 1, 1, eyeCorePaint);
  }

  void _paintRain(Canvas canvas, Size size) {
    final rainPaint = Paint()
      ..color = PixelColors.completed.withValues(alpha: 0.16)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    const dropCount = 34;
    for (var i = 0; i < dropCount; i++) {
      final seedX = ((i * 73) % 100) / 100.0;
      final seedY = ((i * 41) % 100) / 100.0;
      final speed = 1.0 + (i % 3) * 0.35;

      final x = (seedX * size.width - progress * 42 * speed) % size.width;
      final y = ((seedY + progress * speed) % 1.0) * size.height;
      final length = 10.0 + (i % 4) * 4.5;

      canvas.drawLine(
        Offset(x, y),
        Offset(x - 3.0, y + length),
        rainPaint,
      );
    }
  }

  void _paintScanlines(Canvas canvas, Size size) {
    final scanPaint = Paint()
      ..color = PixelColors.dialogueBorder.withValues(alpha: 0.12);
    for (var y = 0.0; y < size.height; y += 6.0) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1.5), scanPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GloomyCampusPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.showRectorSilhouette != showRectorSilhouette ||
        oldDelegate.showRain != showRain ||
        oldDelegate.rectorOpacity != rectorOpacity;
  }
}

/// [LightningOverlay] efektini dışarıdan (örn. T0/T5 açılışı veya kritik anlarda)
/// manuel tetiklemek için kullanılan denetleyici.
class LightningController extends ChangeNotifier {
  int _triggerCount = 0;

  int get triggerCount => _triggerCount;

  /// Ekranda şimşek parlaması ve hafif sarsıntı efektini tetikler.
  void triggerFlash() {
    _triggerCount += 1;
    notifyListeners();
  }
}

/// Şimşek (beyaz parlama) ve hafif ekran titremesi efekti katmanı.
/// Hem [controller] ile istendiğinde hem de [autoFlashInterval] ile
/// belirli aralıklarla otomatik tetiklenebilir.
class LightningOverlay extends StatefulWidget {
  final Widget child;
  final LightningController? controller;
  final Duration? autoFlashInterval;
  final bool enableShake;
  final VoidCallback? onFlashStart;

  const LightningOverlay({
    super.key,
    required this.child,
    this.controller,
    this.autoFlashInterval,
    this.enableShake = true,
    this.onFlashStart,
  });

  @override
  State<LightningOverlay> createState() => _LightningOverlayState();
}

class _LightningOverlayState extends State<LightningOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flashController;
  Timer? _autoFlashTimer;

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );

    widget.controller?.addListener(_handleExternalTrigger);
    _configureAutoTimer();
  }

  @override
  void didUpdateWidget(covariant LightningOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleExternalTrigger);
      widget.controller?.addListener(_handleExternalTrigger);
    }
    if (oldWidget.autoFlashInterval != widget.autoFlashInterval) {
      _configureAutoTimer();
    }
  }

  @override
  void dispose() {
    _autoFlashTimer?.cancel();
    widget.controller?.removeListener(_handleExternalTrigger);
    _flashController.dispose();
    super.dispose();
  }

  void _configureAutoTimer() {
    _autoFlashTimer?.cancel();
    final interval = widget.autoFlashInterval;
    if (interval == null || interval <= Duration.zero) return;

    _autoFlashTimer = Timer.periodic(interval, (_) {
      if (mounted) {
        _triggerFlash();
      }
    });
  }

  void _handleExternalTrigger() {
    if (mounted) {
      _triggerFlash();
    }
  }

  void _triggerFlash() {
    widget.onFlashStart?.call();
    _flashController.forward(from: 0.0);
  }

  /// Çift pikli şimşek parlama opaklığı (0.0 - 0.72).
  double _flashOpacity(double t) {
    if (t <= 0.0 || t >= 1.0) return 0.0;
    if (t < 0.10) return (t / 0.10) * 0.68;
    if (t < 0.24) return (1.0 - (t - 0.10) / 0.14) * 0.68;
    if (t < 0.34) return ((t - 0.24) / 0.10) * 0.45;
    if (t < 0.68) return (1.0 - (t - 0.34) / 0.34) * 0.45;
    return 0.0;
  }

  /// Şimşek sırasında sönümlenen hafif piksel sarsıntı ofseti.
  Offset _shakeOffset(double t) {
    if (!widget.enableShake || t <= 0.0 || t >= 0.65) {
      return Offset.zero;
    }
    final decay = 1.0 - (t / 0.65);
    final dx = math.sin(t * math.pi * 10) * 5.0 * decay;
    final dy = math.cos(t * math.pi * 8) * 2.5 * decay;
    return Offset(dx, dy);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flashController,
      child: widget.child,
      builder: (context, child) {
        final t = _flashController.value;
        final opacity = _flashOpacity(t);
        final offset = _shakeOffset(t);

        return Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: offset,
              child: child,
            ),
            if (opacity > 0.001)
              IgnorePointer(
                child: ColoredBox(
                  color: PixelColors.dialogueWhite.withValues(alpha: opacity),
                ),
              ),
          ],
        );
      },
    );
  }
}
