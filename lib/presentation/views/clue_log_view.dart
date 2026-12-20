import 'package:flutter/material.dart';

import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/audio_controller.dart';

/// 5. Zorunlu Ekran: İpucu Günlüğü (ClueLogView).
/// Aktif oturumda keşfedilen tüm ipucu parçalarını retro kanıt kartları olarak listeler.
class ClueLogView extends StatelessWidget {
  final GameViewModel viewModel;
  final AudioController audioController;

  const ClueLogView({
    super.key,
    required this.viewModel,
    required this.audioController,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İPUCU GÜNLÜĞÜ'),
        actions: [
          ListenableBuilder(
            listenable: audioController,
            builder: (context, _) {
              final muted = audioController.isMuted;
              return IconButton(
                tooltip: muted ? 'Sesi Aç' : 'Sessize Al',
                icon: Icon(
                  muted ? Icons.volume_off : Icons.volume_up,
                  color: muted ? PixelColors.locked : PixelColors.ready,
                ),
                onPressed: audioController.toggleMute,
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final clues = viewModel.activeSession?.discoveredClues ?? const [];

          if (clues.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  constraints: const BoxConstraints(maxWidth: 440),
                  decoration: PixelTheme.pixelPanelDecoration(
                    borderColor: PixelColors.locked,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.folder_off_sharp,
                        size: 44,
                        color: PixelColors.locked,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'HENÜZ KEŞFEDİLEN İPUCU YOK',
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: PixelColors.dialogueWhite,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'İstasyon görevlerini tamamladıkça elde ettiğin kod parçaları ve gizli notlar otomatik olarak burada saklanacak.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: PixelColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: clues.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final clue = clues[index];
              final number = (index + 1).toString().padLeft(2, '0');

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: PixelTheme.pixelPanelDecoration(
                  borderColor: PixelColors.inProgress,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          color: PixelColors.inProgress,
                          child: Text(
                            'KANIT #$number',
                            style: textTheme.labelMedium?.copyWith(
                              color: PixelColors.dialogueBorder,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.description_sharp,
                          size: 16,
                          color: PixelColors.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      clue,
                      style: textTheme.bodyLarge?.copyWith(
                        color: PixelColors.dialogueWhite,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
