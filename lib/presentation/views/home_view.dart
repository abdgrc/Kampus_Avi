import 'package:flutter/material.dart';

import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/atmospheric_backdrop.dart';
import '../widgets/audio_controller.dart';
import 'intro_story_view.dart';
import 'quest_map_view.dart';
import 'results_history_view.dart';

/// 1. Zorunlu Ekran: Ana Ekran (HomeView).
/// Gölgeli rektör silueti, şimşek atmosferi, senaryo başlığı ve ana navigasyon.
class HomeView extends StatefulWidget {
  final GameViewModel viewModel;
  final AudioController audioController;

  const HomeView({
    super.key,
    required this.viewModel,
    required this.audioController,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final LightningController _lightningController = LightningController();

  @override
  void dispose() {
    _lightningController.dispose();
    super.dispose();
  }

  void _openIntroStory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => IntroStoryView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
        ),
      ),
    );
  }

  void _openQuestMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestMapView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
        ),
      ),
    );
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultsHistoryView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
          showFinalReveal: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: PixelColors.surface.withValues(alpha: 0.90),
        title: const Text('CAMPUS QUEST'),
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
        autoFlashInterval: const Duration(seconds: 12),
        onFlashStart: widget.audioController.playThunder,
        child: AtmosphericBackdrop(
          showRectorSilhouette: true,
          showRain: true,
          child: SafeArea(
            child: ListenableBuilder(
              listenable: widget.viewModel,
              builder: (context, _) {
                final vm = widget.viewModel;
                final activeSession = vm.activeSession;

                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 110),
                          // Senaryo Başlık Kartı
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: PixelTheme.pixelPanelDecoration(
                              backgroundColor:
                                  PixelColors.surface.withValues(alpha: 0.92),
                              borderColor: PixelColors.dialogueWhite,
                              borderWidth: 2.5,
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  color: PixelColors.error,
                                  child: Text(
                                    'GİZEMLİ KAMPÜS DOSYASI',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: PixelColors.dialogueWhite,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  vm.scenario.title
                                      .replaceAll('i', 'İ')
                                      .replaceAll('ı', 'I')
                                      .toUpperCase(),
                                  textAlign: TextAlign.center,
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: PixelColors.dialogueWhite,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Gece 02:00 kesintilerinin ve kayıp akademisyenlerin sırrını çöz.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: PixelColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Yükleniyor durumu
                          if (vm.isLoading)
                            Container(
                              padding: const EdgeInsets.all(16),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: PixelTheme.pixelPanelDecoration(
                                borderColor: PixelColors.completed,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: PixelColors.completed,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text('Oturum verileri yükleniyor...'),
                                ],
                              ),
                            ),

                          // Hata durumu
                          if (vm.errorMessage != null)
                            Container(
                              padding: const EdgeInsets.all(14),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: PixelTheme.pixelPanelDecoration(
                                backgroundColor:
                                    PixelColors.error.withValues(alpha: 0.16),
                                borderColor: PixelColors.error,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.warning_amber_sharp,
                                    color: PixelColors.error,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      vm.errorMessage!,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: PixelColors.dialogueWhite,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // 1. OYUNA DEVAM ET (Aktif oturum varsa görünür)
                          if (vm.hasActiveSession && activeSession != null) ...[
                            ElevatedButton.icon(
                              onPressed: vm.isLoading ? null : _openQuestMap,
                              icon: const Icon(Icons.play_arrow_sharp),
                              label: Text(
                                'OYUNA DEVAM ET (${activeSession.totalScore}/500 PUAN)',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: PixelColors.completed,
                                foregroundColor: PixelColors.dialogueBorder,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // 2. YENİ OYUN BAŞLAT (Önce T0 Giriş Hikâyesi açılır)
                          ElevatedButton.icon(
                            onPressed: vm.isLoading ? null : _openIntroStory,
                            icon: const Icon(Icons.bolt_sharp),
                            label: const Text('YENİ OYUN BAŞLAT'),
                          ),
                          const SizedBox(height: 12),

                          // 3. OTURUM GEÇMİŞİ
                          OutlinedButton.icon(
                            onPressed: vm.isLoading ? null : _openHistory,
                            icon: const Icon(Icons.history_sharp),
                            label: Text(
                              'OTURUM GEÇMİŞİ (${vm.sessionHistory.length})',
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  PixelColors.surface.withValues(alpha: 0.90),
                              side: const BorderSide(
                                color: PixelColors.dialogueWhite,
                                width: 2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
