import 'package:flutter/material.dart';

import '../../domain/entities/quest_task.dart';
import '../theme/pixel_theme.dart';
import '../viewmodels/game_viewmodel.dart';
import '../widgets/audio_controller.dart';
import '../widgets/pixel_dialogue_box.dart';
import 'clue_log_view.dart';
import 'results_history_view.dart';

/// 4. Zorunlu Ekran: Görev Detay, Cevap ve İpucu Ekranı.
/// İstasyon hikâyesini, dinamik cevap girişini (çoktan seçmeli/sayısal/kısa metin),
/// idempotent ipucu sistemini ve tamamlanma sonrası yönlendirmeyi sunar.
class TaskDetailView extends StatefulWidget {
  final GameViewModel viewModel;
  final AudioController audioController;
  final String taskId;

  const TaskDetailView({
    super.key,
    required this.viewModel,
    required this.audioController,
    required this.taskId,
  });

  @override
  State<TaskDetailView> createState() => _TaskDetailViewState();
}

class _TaskDetailViewState extends State<TaskDetailView> {
  final TextEditingController _answerController = TextEditingController();
  String? _selectedOption;
  String? _errorFeedback;
  String? _hintStatusMessage;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _requestHint(int hintIndex) async {
    final result = await widget.viewModel.requestHint(widget.taskId, hintIndex);
    if (!mounted) return;

    if (!result.isSuccess) {
      await widget.audioController.playError();
      setState(() {
        _errorFeedback = result.message;
      });
      return;
    }

    setState(() {
      _errorFeedback = null;
      _hintStatusMessage = result.stateChanged
          ? 'İpucu ${hintIndex + 1} açıldı (-10 puan uygulandı).'
          : 'İpucu ${hintIndex + 1} daha önce açılmıştı (tekrar görüntülemede ek ceza uygulanmaz).';
    });
  }

  Future<void> _submitAnswer(QuestTask task) async {
    if (_isSubmitting) return;

    final rawAnswer = task.answerType == AnswerType.multipleChoice
        ? (_selectedOption ?? '')
        : _answerController.text;

    if (rawAnswer.trim().isEmpty) {
      await widget.audioController.playError();
      setState(() {
        _errorFeedback = task.answerType == AnswerType.multipleChoice
            ? 'Lütfen önce bir seçenek işaretle.'
            : 'Lütfen cevabını gir.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorFeedback = null;
    });

    final result = await widget.viewModel.submitAnswer(
      widget.taskId,
      rawAnswer,
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (!result.isSuccess) {
      await widget.audioController.playError();
      setState(() {
        _errorFeedback = result.message;
      });
      return;
    }

    await widget.audioController.playSuccess();
    if (!mounted) return;

    // Son görev (T5) tamamlandıysa Final Aydınlanma ekranına geçiş yap
    if (widget.viewModel.pendingFinalReveal) {
      widget.viewModel.acknowledgeFinalReveal();
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultsHistoryView(
            viewModel: widget.viewModel,
            audioController: widget.audioController,
            showFinalReveal: true,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final session = widget.viewModel.activeSession;
        final progress = session?.taskProgress[widget.taskId];

        if (session == null || progress == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('GÖREV DETAYI')),
            body: const Center(
              child: Text('Görev bilgisi veya aktif oturum bulunamadı.'),
            ),
          );
        }

        final task = progress.task;
        final status = progress.status;
        final statusColor = PixelColors.forStatus(status);
        final isCompleted = status == TaskStatus.completed;
        final isInProgress = status == TaskStatus.inProgress;
        final guidance =
            widget.viewModel.engineService.getDynamicGuidance(session, task);

        return Scaffold(
          appBar: AppBar(
            title: Text('${task.id} • ${task.stationName}'),
            actions: [
              IconButton(
                tooltip: 'İpucu Günlüğü',
                icon: const Icon(Icons.menu_book_sharp),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ClueLogView(
                        viewModel: widget.viewModel,
                        audioController: widget.audioController,
                      ),
                    ),
                  );
                },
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
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Görev Durum ve Puan Özeti
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: PixelTheme.pixelPanelDecoration(
                        borderColor: statusColor,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.title.toUpperCase(),
                                  style: textTheme.titleMedium?.copyWith(
                                    color: PixelColors.dialogueWhite,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'İstasyon: ${task.stationCode} • Yanlış: ${progress.wrongAttempts} • İpucu: ${progress.distinctHintsUsed}/${task.hints.length}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: PixelColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            color: statusColor,
                            child: Text(
                              isCompleted
                                  ? '+${progress.earnedScore} PUAN'
                                  : 'OLASI: ${progress.calculateCurrentScore()}',
                              style: textTheme.labelMedium?.copyWith(
                                color: PixelColors.dialogueBorder,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // İstasyon Hikâyesi (PixelDialogueBox)
                    PixelDialogueBox(
                      speakerName: task.stationName,
                      text: task.storyText,
                      animate: !isCompleted,
                      onCharacterTick:
                          widget.audioController.playTypewriterTick,
                    ),
                    const SizedBox(height: 16),

                    // Soru Kartı
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: PixelTheme.pixelPanelDecoration(
                        borderColor: PixelColors.dialogueWhite,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GÖREV SORUSU',
                            style: textTheme.labelMedium?.copyWith(
                              color: PixelColors.inProgress,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            task.questionText,
                            style: textTheme.titleSmall?.copyWith(
                              color: PixelColors.dialogueWhite,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Yanlış Cevap / Hata Uyarı Kutusu
                    if (_errorFeedback != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: PixelTheme.pixelPanelDecoration(
                          backgroundColor:
                              PixelColors.error.withValues(alpha: 0.18),
                          borderColor: PixelColors.error,
                          hardShadow: false,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_sharp,
                              color: PixelColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorFeedback!,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: PixelColors.dialogueWhite,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Cevap Alanı (Devam Ediyorsa)
                    if (isInProgress) ...[
                      _buildAnswerInput(context, task),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed:
                            _isSubmitting ? null : () => _submitAnswer(task),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: PixelColors.dialogueBorder,
                                ),
                              )
                            : const Icon(Icons.send_sharp),
                        label: Text(
                          _isSubmitting ? 'KONTROL EDİLİYOR...' : 'CEVABI GÖNDER',
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Tamamlanma Sonrası Özet ve Sonraki Yönlendirme
                    if (isCompleted) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: PixelTheme.pixelPanelDecoration(
                          backgroundColor:
                              PixelColors.completed.withValues(alpha: 0.14),
                          borderColor: PixelColors.completed,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_sharp,
                                  color: PixelColors.completed,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'GÖREV TAMAMLANDI! (+${progress.earnedScore} PUAN)',
                                    style: textTheme.titleSmall?.copyWith(
                                      color: PixelColors.completed,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'KEŞFEDİLEN İPUCU:',
                              style: textTheme.labelMedium?.copyWith(
                                color: PixelColors.inProgress,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              task.discoveredClue,
                              style: textTheme.bodyMedium?.copyWith(
                                color: PixelColors.dialogueWhite,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      PixelDialogueBox(
                        speakerName: 'SONRAKİ YÖNLENDİRME',
                        text: guidance,
                        animate: false,
                        showContinueIndicator: false,
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (session.isCompleted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                builder: (_) => ResultsHistoryView(
                                  viewModel: widget.viewModel,
                                  audioController: widget.audioController,
                                  showFinalReveal: true,
                                ),
                              ),
                            );
                          } else {
                            Navigator.of(context).pop();
                          }
                        },
                        icon: Icon(
                          session.isCompleted
                              ? Icons.auto_awesome_sharp
                              : Icons.map_sharp,
                        ),
                        label: Text(
                          session.isCompleted
                              ? 'FİNAL AYDINLANMASINI GÖR'
                              : 'GÖREV HARİTASINA DÖN',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PixelColors.completed,
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // İpucu Bölümü (2 İpucu + İdempotency Bilgilendirmesi)
                    _buildHintsSection(
                      context: context,
                      task: task,
                      usedHintIndices: progress.usedHintIndices,
                      isInProgress: isInProgress,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnswerInput(BuildContext context, QuestTask task) {
    final textTheme = Theme.of(context).textTheme;

    switch (task.answerType) {
      case AnswerType.multipleChoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < task.options.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final option = task.options[i];
                  final isSelected = _selectedOption == option;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedOption = option;
                        _errorFeedback = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? PixelColors.ready.withValues(alpha: 0.2)
                            : PixelColors.surface,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: isSelected
                              ? PixelColors.ready
                              : PixelColors.borderMuted,
                          width: isSelected ? 2.5 : 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            isSelected ? '[X]' : '[ ]',
                            style: textTheme.labelLarge?.copyWith(
                              color: isSelected
                                  ? PixelColors.ready
                                  : PixelColors.textSecondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              option,
                              style: textTheme.bodyLarge?.copyWith(
                                color: PixelColors.dialogueWhite,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        );

      case AnswerType.numeric:
        return TextField(
          controller: _answerController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Sayısal Cevap',
            hintText: 'Örn: 2026',
            prefixIcon: Icon(Icons.dialpad_sharp),
          ),
          onSubmitted: (_) => _submitAnswer(task),
        );

      case AnswerType.shortText:
        return TextField(
          controller: _answerController,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Kısa Metin Cevabı',
            hintText: 'Cevabını buraya yaz...',
            prefixIcon: Icon(Icons.terminal_sharp),
          ),
          onSubmitted: (_) => _submitAnswer(task),
        );
    }
  }

  Widget _buildHintsSection({
    required BuildContext context,
    required QuestTask task,
    required Set<int> usedHintIndices,
    required bool isInProgress,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final openedSorted = usedHintIndices.toList()..sort();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: PixelTheme.pixelPanelDecoration(
        borderColor: PixelColors.inProgress,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_sharp,
                color: PixelColors.inProgress,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'İPUCU SİSTEMİ (-10 PUAN / YENİ İPUCU)',
                  style: textTheme.titleSmall?.copyWith(
                    color: PixelColors.inProgress,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Daha önce açtığın bir ipucunu tekrar görüntülemek ek puan cezası uygulamaz.',
            style: textTheme.bodySmall?.copyWith(
              color: PixelColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < task.hints.length; i++)
                OutlinedButton.icon(
                  onPressed: (isInProgress || usedHintIndices.contains(i))
                      ? () => _requestHint(i)
                      : null,
                  icon: Icon(
                    usedHintIndices.contains(i)
                        ? Icons.visibility_sharp
                        : Icons.lock_open_sharp,
                    size: 16,
                  ),
                  label: Text(
                    usedHintIndices.contains(i)
                        ? 'İPUCU ${i + 1} (AÇILDI • EK CEZA YOK)'
                        : 'İPUCU ${i + 1} AL (-10 PUAN)',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: usedHintIndices.contains(i)
                        ? PixelColors.completed
                        : PixelColors.inProgress,
                    side: BorderSide(
                      color: usedHintIndices.contains(i)
                          ? PixelColors.completed
                          : PixelColors.inProgress,
                      width: 2,
                    ),
                  ),
                ),
            ],
          ),
          if (_hintStatusMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _hintStatusMessage!,
              style: textTheme.labelMedium?.copyWith(
                color: PixelColors.completed,
              ),
            ),
          ],
          if (openedSorted.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final hintIdx in openedSorted) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: PixelColors.bgDark,
                  border: Border.all(color: PixelColors.inProgress, width: 1.5),
                ),
                child: Text(
                  'İpucu ${hintIdx + 1}: ${task.hints[hintIdx]}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: PixelColors.dialogueWhite,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
