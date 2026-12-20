import 'package:flutter/material.dart';

import '../../domain/entities/game_session.dart';
import '../../domain/entities/quest_task.dart';
import '../../domain/patterns/composite/quest_component.dart';
import '../../domain/patterns/state/task_state.dart';
import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/audio_controller.dart';
import 'clue_log_view.dart';
import 'qr_scanner_view.dart';
import 'results_history_view.dart';
import 'task_detail_view.dart';

/// 2. Zorunlu Ekran (Görev Haritası / Listesi):
/// Composite gruplarını (Gölgedeki İzler, Büyük Yüzleşme), dinamik tamamlanma
/// yüzdelerini, kilitli önkoşul uyarılarını ve toplam puanı gösterir.
class QuestMapView extends StatefulWidget {
  final GameViewModel viewModel;
  final AudioController audioController;

  const QuestMapView({
    super.key,
    required this.viewModel,
    required this.audioController,
  });

  @override
  State<QuestMapView> createState() => _QuestMapViewState();
}

class _QuestMapViewState extends State<QuestMapView> {
  bool _openingFinalReveal = false;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingFinalReveal();
    });
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    _checkPendingFinalReveal();
  }

  void _checkPendingFinalReveal() {
    if (!mounted || _openingFinalReveal) return;
    if (!widget.viewModel.pendingFinalReveal) return;

    _openingFinalReveal = true;
    widget.viewModel.acknowledgeFinalReveal();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultsHistoryView(
            viewModel: widget.viewModel,
            audioController: widget.audioController,
            showFinalReveal: true,
          ),
        ),
      );
      if (mounted) {
        _openingFinalReveal = false;
      }
    });
  }

  void _openClueLog() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClueLogView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
        ),
      ),
    );
  }

  void _openQrScanner({String? suggestedStationName}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrScannerView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
          suggestedStationName: suggestedStationName,
        ),
      ),
    );
  }

  void _openTaskDetail(String taskId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailView(
          viewModel: widget.viewModel,
          audioController: widget.audioController,
          taskId: taskId,
        ),
      ),
    );
  }

  void _handleTaskTap(GameSession session, TaskProgressContext progress) {
    final task = progress.task;
    switch (progress.status) {
      case TaskStatus.inProgress:
      case TaskStatus.completed:
        _openTaskDetail(task.id);
        break;
      case TaskStatus.ready:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${task.stationName} için istasyon QR kodunu tarat veya kodu elle gir.',
              ),
            ),
          );
        _openQrScanner(suggestedStationName: task.stationName);
        break;
      case TaskStatus.locked:
        widget.audioController.playError();
        final completed = session.completedTaskIds;
        final missing = task.prerequisites
            .where((id) => !completed.contains(id))
            .toList();
        final missingText =
            missing.isEmpty ? task.prerequisites.join(', ') : missing.join(', ');
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Bu görev kilitli. Önce $missingText görevlerini tamamlamalısın.',
              ),
            ),
          );
        break;
    }
  }

  String _statusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.locked:
        return 'KİLİTLİ';
      case TaskStatus.ready:
        return 'HAZIR';
      case TaskStatus.inProgress:
        return 'DEVAM EDİYOR';
      case TaskStatus.completed:
        return 'TAMAMLANDI';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GÖREV HARİTASI'),
        actions: [
          ListenableBuilder(
            listenable: widget.viewModel,
            builder: (context, _) {
              final clueCount =
                  widget.viewModel.activeSession?.discoveredClues.length ?? 0;
              return IconButton(
                tooltip: 'İpucu Günlüğü ($clueCount)',
                icon: Badge(
                  isLabelVisible: clueCount > 0,
                  backgroundColor: PixelColors.inProgress,
                  textColor: PixelColors.dialogueBorder,
                  label: Text('$clueCount'),
                  child: const Icon(Icons.menu_book_sharp),
                ),
                onPressed: _openClueLog,
              );
            },
          ),
          IconButton(
            tooltip: 'QR Tara',
            icon: const Icon(Icons.qr_code_scanner_sharp),
            onPressed: () => _openQrScanner(),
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
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          final session = vm.activeSession;

          if (session == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: PixelTheme.pixelPanelDecoration(
                    borderColor: PixelColors.error,
                  ),
                  child: const Text(
                    'Aktif bir oyun oturumu bulunamadı. Ana ekrandan yeni oyun başlatabilirsin.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }

          final completedIds = session.completedTaskIds;
          final totalTasks = vm.scenario.allTasks.length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Üst HUD: Puan + Hızlı Aksiyonlar
              Container(
                padding: const EdgeInsets.all(14),
                decoration: PixelTheme.pixelPanelDecoration(
                  borderColor: PixelColors.completed,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vm.scenario.title.toUpperCase(),
                              style: textTheme.labelMedium?.copyWith(
                                color: PixelColors.textSecondary,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${session.totalScore} / 500 PUAN',
                              style: textTheme.headlineSmall?.copyWith(
                                color: PixelColors.ready,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: PixelColors.bgDark,
                            border: Border.all(
                              color: PixelColors.completed,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            '${completedIds.length} / $totalTasks GÖREV',
                            style: textTheme.labelLarge?.copyWith(
                              color: PixelColors.completed,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openQrScanner(),
                            icon: const Icon(Icons.qr_code_scanner_sharp),
                            label: const Text('QR TARA'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openClueLog,
                            icon: const Icon(Icons.menu_book_sharp),
                            label: Text(
                              'İPUÇLARI (${session.discoveredClues.length})',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (vm.lastDynamicGuidance != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: PixelTheme.pixelPanelDecoration(
                    backgroundColor:
                        PixelColors.completed.withValues(alpha: 0.14),
                    borderColor: PixelColors.completed,
                    hardShadow: false,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.explore_sharp,
                        color: PixelColors.completed,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          vm.lastDynamicGuidance!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: PixelColors.dialogueWhite,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Composite Görev Grupları
              for (final group in vm.scenario.groups) ...[
                _buildGroupSection(
                  context: context,
                  group: group,
                  session: session,
                  completedIds: completedIds,
                ),
                const SizedBox(height: 18),
              ],

              if (session.isCompleted)
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ResultsHistoryView(
                          viewModel: widget.viewModel,
                          audioController: widget.audioController,
                          showFinalReveal: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.auto_awesome_sharp),
                  label: const Text('FİNAL AYDINLANMASINI GÖR'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PixelColors.completed,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGroupSection({
    required BuildContext context,
    required TaskGroup group,
    required GameSession session,
    required Set<String> completedIds,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final percentage = group.completionPercentage(completedIds);
    final doneCount = group.completedTaskCount(completedIds);
    final totalCount = group.totalTaskCount();
    final tasks = group.flattenTasks();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: PixelTheme.pixelPanelDecoration(
        borderColor: PixelColors.borderMuted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${group.id} • ${group.title.toUpperCase()}',
                  style: textTheme.titleMedium?.copyWith(
                    color: PixelColors.dialogueWhite,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                '$doneCount/$totalCount (%${percentage.toStringAsFixed(0)})',
                style: textTheme.labelLarge?.copyWith(
                  color: percentage >= 100
                      ? PixelColors.completed
                      : PixelColors.ready,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Piksel İlerleme Çubuğu
          _PixelProgressBar(percentage: percentage),
          const SizedBox(height: 12),
          for (var i = 0; i < tasks.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildTaskCard(
              context: context,
              session: session,
              task: tasks[i],
              completedIds: completedIds,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskCard({
    required BuildContext context,
    required GameSession session,
    required QuestTask task,
    required Set<String> completedIds,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final progress = session.taskProgress[task.id]!;
    final status = progress.status;
    final statusColor = PixelColors.forStatus(status);

    final missingPrereqs = task.prerequisites
        .where((id) => !completedIds.contains(id))
        .toList();

    return InkWell(
      onTap: () => _handleTaskTap(session, progress),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: PixelColors.bgDark,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: statusColor, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  color: statusColor,
                  child: Text(
                    task.id,
                    style: textTheme.labelMedium?.copyWith(
                      color: PixelColors.dialogueBorder,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task.stationName,
                    style: textTheme.titleSmall?.copyWith(
                      color: status == TaskStatus.locked
                          ? PixelColors.locked
                          : PixelColors.dialogueWhite,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: statusColor, width: 1.5),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              task.title,
              style: textTheme.bodyMedium?.copyWith(
                color: status == TaskStatus.locked
                    ? PixelColors.locked
                    : PixelColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            if (status == TaskStatus.locked)
              Row(
                children: [
                  const Icon(
                    Icons.lock_sharp,
                    size: 14,
                    color: PixelColors.locked,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Önkoşul: ${missingPrereqs.isEmpty ? task.prerequisites.join(', ') : missingPrereqs.join(', ')}',
                      style: textTheme.labelMedium?.copyWith(
                        color: PixelColors.locked,
                      ),
                    ),
                  ),
                ],
              ),
            if (status == TaskStatus.ready)
              Row(
                children: [
                  const Icon(
                    Icons.qr_code_2_sharp,
                    size: 14,
                    color: PixelColors.ready,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'İstasyon QR kodunu tarat (${task.stationCode})',
                    style: textTheme.labelMedium?.copyWith(
                      color: PixelColors.ready,
                    ),
                  ),
                ],
              ),
            if (status == TaskStatus.inProgress)
              Row(
                children: [
                  const Icon(
                    Icons.edit_note_sharp,
                    size: 15,
                    color: PixelColors.inProgress,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Görevi aç ve cevabı gönder • Yanlış: ${progress.wrongAttempts} | İpucu: ${progress.distinctHintsUsed}',
                    style: textTheme.labelMedium?.copyWith(
                      color: PixelColors.inProgress,
                    ),
                  ),
                ],
              ),
            if (status == TaskStatus.completed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kazanılan Puan: +${progress.earnedScore}',
                    style: textTheme.labelMedium?.copyWith(
                      color: PixelColors.completed,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Detayı Gör ›',
                    style: textTheme.labelMedium?.copyWith(
                      color: PixelColors.textSecondary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _PixelProgressBar extends StatelessWidget {
  final double percentage;

  const _PixelProgressBar({required this.percentage});

  @override
  Widget build(BuildContext context) {
    final clamped = (percentage / 100.0).clamp(0.0, 1.0);
    final fillColor =
        percentage >= 100.0 ? PixelColors.completed : PixelColors.ready;

    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: PixelColors.bgDark,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: PixelColors.dialogueBorder, width: 2),
      ),
      padding: const EdgeInsets.all(2),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          heightFactor: 1.0,
          child: ColoredBox(color: fillColor),
        ),
      ),
    );
  }
}
