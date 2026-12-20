import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/pixel_theme.dart';

/// Retro 16-bit RPG konuşma kutusu.
/// - Beyaz arka plan (`#FFFFFF`), kalın siyah dış çerçeve ve iç piksel çerçevesi.
/// - Harf harf akan daktilo (typewriter) animasyonu; dokunulunca metni anında tamamlar.
/// - Opsiyonel konuşmacı etiketi (`speakerName`) ve bitişte yanıp sönen piksel ok (`▼`).
class PixelDialogueBox extends StatefulWidget {
  final String text;
  final String? speakerName;
  final Duration charDuration;
  final bool animate;
  final bool showContinueIndicator;
  final VoidCallback? onCharacterTick;
  final VoidCallback? onCompleted;
  final VoidCallback? onTapWhenComplete;

  const PixelDialogueBox({
    super.key,
    required this.text,
    this.speakerName,
    this.charDuration = const Duration(milliseconds: 24),
    this.animate = true,
    this.showContinueIndicator = true,
    this.onCharacterTick,
    this.onCompleted,
    this.onTapWhenComplete,
  });

  @override
  State<PixelDialogueBox> createState() => _PixelDialogueBoxState();
}

class _PixelDialogueBoxState extends State<PixelDialogueBox> {
  Timer? _typewriterTimer;
  Timer? _blinkTimer;
  int _visibleCharCount = 0;
  bool _isComplete = false;
  bool _arrowVisible = true;

  @override
  void initState() {
    super.initState();
    _startTypewriter();
  }

  @override
  void didUpdateWidget(covariant PixelDialogueBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.animate != widget.animate) {
      _startTypewriter();
    }
  }

  @override
  void dispose() {
    _typewriterTimer?.cancel();
    _blinkTimer?.cancel();
    super.dispose();
  }

  void _startTypewriter() {
    _typewriterTimer?.cancel();
    _blinkTimer?.cancel();

    if (!widget.animate || widget.text.isEmpty) {
      _visibleCharCount = widget.text.length;
      _isComplete = true;
      _startArrowBlink();
      return;
    }

    _visibleCharCount = 0;
    _isComplete = false;
    _arrowVisible = true;

    _typewriterTimer = Timer.periodic(widget.charDuration, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_visibleCharCount < widget.text.length) {
        setState(() {
          _visibleCharCount += 1;
        });

        final currentChar = widget.text[_visibleCharCount - 1];
        if (currentChar.trim().isNotEmpty) {
          widget.onCharacterTick?.call();
        }
      }

      if (_visibleCharCount >= widget.text.length) {
        _finishTypewriter();
      }
    });
  }

  void _finishTypewriter() {
    _typewriterTimer?.cancel();
    if (_isComplete) return;

    setState(() {
      _visibleCharCount = widget.text.length;
      _isComplete = true;
    });

    _startArrowBlink();
    widget.onCompleted?.call();
  }

  void _startArrowBlink() {
    _blinkTimer?.cancel();
    if (!widget.showContinueIndicator) return;

    _blinkTimer = Timer.periodic(const Duration(milliseconds: 520), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _arrowVisible = !_arrowVisible;
      });
    });
  }

  void _handleTap() {
    if (!_isComplete) {
      _finishTypewriter();
    } else {
      widget.onTapWhenComplete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleText = widget.text.substring(
      0,
      _visibleCharCount.clamp(0, widget.text.length),
    );
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.speakerName != null &&
              widget.speakerName!.trim().isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: const BoxDecoration(
                color: PixelColors.dialogueBorder,
                border: Border(
                  top: BorderSide(color: PixelColors.dialogueWhite, width: 2),
                  left: BorderSide(color: PixelColors.dialogueWhite, width: 2),
                  right: BorderSide(color: PixelColors.dialogueWhite, width: 2),
                ),
              ),
              child: Text(
                widget.speakerName!.toUpperCase(),
                style: textTheme.labelLarge?.copyWith(
                  color: PixelColors.dialogueWhite,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          // Kalın siyah dış çerçeve + beyaz boşluk + iç piksel çerçeve
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: PixelColors.dialogueWhite,
              borderRadius: BorderRadius.zero,
              border: Border.fromBorderSide(
                BorderSide(color: PixelColors.dialogueBorder, width: 3.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: PixelColors.dialogueBorder,
                  offset: Offset(5, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            padding: const EdgeInsets.all(3),
            child: Container(
              decoration: const BoxDecoration(
                color: PixelColors.dialogueWhite,
                borderRadius: BorderRadius.zero,
                border: Border.fromBorderSide(
                  BorderSide(color: PixelColors.dialogueBorder, width: 1.5),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    visibleText,
                    style: textTheme.bodyLarge?.copyWith(
                      color: PixelColors.dialogueText,
                      height: 1.45,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _isComplete ? '' : 'Hızlandırmak için dokun...',
                        style: textTheme.labelSmall?.copyWith(
                          color: PixelColors.locked,
                          fontSize: 11,
                        ),
                      ),
                      if (widget.showContinueIndicator)
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: Center(
                            child: AnimatedOpacity(
                              opacity: (_isComplete && _arrowVisible) ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 120),
                              child: Text(
                                '▼',
                                style: textTheme.labelLarge?.copyWith(
                                  color: PixelColors.dialogueBorder,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
