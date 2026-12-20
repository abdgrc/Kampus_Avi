import 'package:flutter/material.dart';

import '../../domain/entities/game_session.dart';
import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/atmospheric_backdrop.dart';
import '../widgets/audio_controller.dart';
import '../widgets/pixel_dialogue_box.dart';
import 'quest_map_view.dart';

/// 6. Zorunlu Ekran: Final Aydınlanma (EKO-2026 Twist) ve Oturum Geçmişi.
class ResultsHistoryView extends StatefulWidget {
  final GameViewModel viewModel;
  final AudioController audioController;
  final bool showFinalReveal;

  const ResultsHistoryView({
    super.key,
    required this.viewModel,
    required this.audioController,
    this.showFinalReveal = false,
  });

  @override
  State<ResultsHistoryView> createState() => _ResultsHistoryViewState();
}

class _ResultsHistoryViewState extends State<ResultsHistoryView> {
  final LightningController _lightningController = LightningController();
  bool _restarting = false;

  @override
  void initState() {
    super.initState();
    if (widget.showFinalReveal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _lightningController.triggerFlash();
        }
      });
    }
  }

  @override
  void dispose() {
    _lightningController.dispose();
    super.dispose();
  }

  Future<void> _playAgain() async {
    if (_restarting) return;
    setState(() {
      _restarting = true;
    });

    await widget.viewModel.startNewGame();
    if (!mounted) return;

    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => QuestMapView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
        ),
      ),
    );
  }

  void _returnHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  GameSession? _resolveRevealSession(GameViewModel vm) {
    final active = vm.activeSession;
    if (active != null && active.isCompleted) {
      return active;
    }
    for (final session in vm.sessionHistory) {
      if (session.isCompleted) return session;
    }
    return active;
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.showFinalReveal ? 'PROTOKOL ÇÖZÜLDÜ' : 'OTURUM GEÇMİŞİ',
        ),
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
          showRectorSilhouette: widget.showFinalReveal,
          showRain: widget.showFinalReveal,
          rectorOpacity: 0.45,
          child: ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final vm = widget.viewModel;
              final revealSession = _resolveRevealSession(vm);
              final history = vm.sessionHistory;
              final totalTasks = vm.scenario.allTasks.length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.showFinalReveal) ...[
                    PixelDialogueBox(
                      speakerName: 'EKO-2026 ÇEKİRDEĞİ',
                      text: vm.scenario.finalRevealStory,
                      onCharacterTick:
                          widget.audioController.playTypewriterTick,
                    ),
                    const SizedBox(height: 16),
                    if (revealSession != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: PixelTheme.pixelPanelDecoration(
                          backgroundColor:
                              PixelColors.surface.withValues(alpha: 0.94),
                          borderColor: PixelColors.ready,
                          borderWidth: 2.5,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'SONUÇ ÖZETİ',
                              style: textTheme.labelLarge?.copyWith(
                                color: PixelColors.completed,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${revealSession.totalScore} / 500 PUAN',
                              style: textTheme.headlineMedium?.copyWith(
                                color: PixelColors.ready,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _StatTile(
                                  label: 'GÖREV',
                                  value:
                                      '${revealSession.completedTaskIds.length}/$totalTasks',
                                  color: PixelColors.completed,
                                ),
                                _StatTile(
                                  label: 'YANLIŞ',
                                  value: '${revealSession.totalWrongAttempts}',
                                  color: PixelColors.error,
                                ),
                                _StatTile(
                                  label: 'İPUCU',
                                  value: '${revealSession.totalHintsUsed}',
                                  color: PixelColors.inProgress,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _restarting ? null : _playAgain,
                            icon: const Icon(Icons.replay_sharp),
                            label: Text(
                              _restarting ? 'BAŞLATILIYOR...' : 'TEKRAR OYNA',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _restarting ? null : _returnHome,
                            icon: const Icon(Icons.home_sharp),
                            label: const Text('ANA SAYFAYA DÖN'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  PixelColors.surface.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Oturum Geçmişi Bölümü
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: PixelTheme.pixelPanelDecoration(
                      backgroundColor:
                          PixelColors.surface.withValues(alpha: 0.94),
                      borderColor: PixelColors.borderMuted,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'OTURUM GEÇMİŞİ',
                              style: textTheme.titleMedium?.copyWith(
                                color: PixelColors.dialogueWhite,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${history.length} KAYIT',
                              style: textTheme.labelMedium?.copyWith(
                                color: PixelColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (history.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              'Henüz kayıtlı bir oyun oturumu bulunmuyor.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: PixelColors.textSecondary,
                              ),
                            ),
                          )
                        else
                          for (var i = 0; i < history.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _buildHistoryCard(
                              context: context,
                              session: history[i],
                              totalTasks: totalTasks,
                            ),
                          ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard({
    required BuildContext context,
    required GameSession session,
    required int totalTasks,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final String statusText;
    final Color statusColor;

    if (session.isCompleted) {
      statusText = 'TAMAMLANDI';
      statusColor = PixelColors.completed;
    } else if (session.isActive) {
      statusText = 'AKTİF';
      statusColor = PixelColors.ready;
    } else {
      statusText = 'ARŞİVLENDİ';
      statusColor = PixelColors.locked;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PixelColors.bgDark,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: statusColor, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      color: statusColor,
                      child: Text(
                        statusText,
                        style: textTheme.labelSmall?.copyWith(
                          color: PixelColors.dialogueBorder,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDateTime(session.startedAt),
                      style: textTheme.bodySmall?.copyWith(
                        color: PixelColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Görev: ${session.completedTaskIds.length}/$totalTasks • Yanlış: ${session.totalWrongAttempts} • İpucu: ${session.totalHintsUsed}',
                  style: textTheme.bodySmall?.copyWith(
                    color: PixelColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${session.totalScore} P',
            style: textTheme.titleMedium?.copyWith(
              color: statusColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          value,
          style: textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: PixelColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
