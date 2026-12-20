import 'package:flutter/material.dart';

import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/atmospheric_backdrop.dart';
import '../widgets/audio_controller.dart';
import '../widgets/pixel_dialogue_box.dart';
import 'quest_map_view.dart';

/// 2. Zorunlu Ekran (T0 Giriş Hikâyesi):
/// Şimşek atmosferi eşliğinde gizemli ihbarı daktilo animasyonuyla sunar ve
/// "GÖREVİ KABUL ET" ile yeni oturumu başlatır.
class IntroStoryView extends StatefulWidget {
  final GameViewModel viewModel;
  final AudioController audioController;

  const IntroStoryView({
    super.key,
    required this.viewModel,
    required this.audioController,
  });

  @override
  State<IntroStoryView> createState() => _IntroStoryViewState();
}

class _IntroStoryViewState extends State<IntroStoryView> {
  final LightningController _lightningController = LightningController();
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _lightningController.triggerFlash();
      }
    });
  }

  @override
  void dispose() {
    _lightningController.dispose();
    super.dispose();
  }

  Future<void> _acceptMission() async {
    if (_starting) return;
    setState(() {
      _starting = true;
    });

    _lightningController.triggerFlash();
    await widget.viewModel.startNewGame();

    if (!mounted) return;

    if (widget.viewModel.activeSession != null) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => QuestMapView(
            viewModel: widget.viewModel,
            audioController: widget.audioController,
          ),
        ),
      );
    } else {
      setState(() {
        _starting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: PixelColors.surface.withValues(alpha: 0.90),
        title: const Text('GİZEMLİ İHBAR • T0'),
        actions: [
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
      body: LightningOverlay(
        controller: _lightningController,
        onFlashStart: widget.audioController.playThunder,
        child: AtmosphericBackdrop(
          showRectorSilhouette: true,
          showRain: true,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 84),
                      PixelDialogueBox(
                        speakerName: 'GİZEMLİ MAİL',
                        text: widget.viewModel.scenario.introStory,
                        onCharacterTick:
                            widget.audioController.playTypewriterTick,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: PixelTheme.pixelPanelDecoration(
                          backgroundColor:
                              PixelColors.surface.withValues(alpha: 0.94),
                          borderColor: PixelColors.inProgress,
                          borderWidth: 2,
                        ),
                        child: Text(
                          'Bu gizemi çözmemde bana yardımcı olabilir misin?',
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            color: PixelColors.dialogueWhite,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (widget.viewModel.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: PixelTheme.pixelPanelDecoration(
                            backgroundColor:
                                PixelColors.error.withValues(alpha: 0.2),
                            borderColor: PixelColors.error,
                          ),
                          child: Text(
                            widget.viewModel.errorMessage!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: PixelColors.dialogueWhite,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      ElevatedButton.icon(
                        onPressed: _starting ? null : _acceptMission,
                        icon: _starting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: PixelColors.dialogueBorder,
                                ),
                              )
                            : const Icon(Icons.check_box_sharp),
                        label: Text(
                          _starting ? 'OTURUM BAŞLATILIYOR...' : 'GÖREVİ KABUL ET',
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _starting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_sharp),
                        label: const Text('GERİ DÖN'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor:
                              PixelColors.surface.withValues(alpha: 0.90),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
