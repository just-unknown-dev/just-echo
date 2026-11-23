import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/services.dart';
import '../../core/theme.dart';
import '../../services/analysis/asr/speech_model_manager.dart';

/// "12.3 MB", rounded for people.
String formatMegabytes(int bytes) {
  final mb = bytes / 1000000;
  return mb >= 10 ? '${mb.round()} MB' : '${mb.toStringAsFixed(1)} MB';
}

/// Settings entry for speech recognition: preview, or the optional
/// on-device model with an explicit, resumable download.
class SpeechModelTile extends StatelessWidget {
  const SpeechModelTile({super.key});

  @override
  Widget build(BuildContext context) {
    final model = appState.speechModel;
    if (model == null) {
      return const ListTile(
        leading: Icon(Icons.graphic_eq_rounded),
        title: Text('Speech analysis: preview'),
        subtitle: Text(
          'Pauses and timing are measured from your recording; words are sample text. '
          'Real speech recognition runs in the Just Echo app on your phone or computer.',
        ),
        isThreeLine: true,
      );
    }
    return SignalBuilder(
      signal: model.status,
      builder: (context, status, _) => _ModelBody(model: model, status: status),
    );
  }
}

class _ModelBody extends StatelessWidget {
  const _ModelBody({required this.model, required this.status});

  final SpeechModelManager model;
  final ModelStatus status;

  Future<void> _confirmRemove(BuildContext context) async {
    final installed = status.phase == ModelPhase.installed;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(installed ? 'Remove the speech model?' : 'Cancel the download?'),
        content: Text(
          installed
              ? 'New recordings will be analysed in preview again, with sample words. Saved results are kept. '
                  'You can download it again any time (${formatMegabytes(model.spec.totalBytes)}).'
              : 'The ${formatMegabytes(status.receivedBytes)} downloaded so far will be deleted.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(installed ? 'Keep' : 'Keep it')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(installed ? 'Remove' : 'Delete download'),
          ),
        ],
      ),
    );
    if (ok ?? false) await model.remove();
  }

  @override
  Widget build(BuildContext context) {
    final size = formatMegabytes(model.spec.totalBytes);
    final progress = '${formatMegabytes(status.receivedBytes)} of $size';
    final muted = context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);

    final String title;
    final String body;
    final List<Widget> actions;
    switch (status.phase) {
      case ModelPhase.installed:
        title = 'Speech recognition: on this device';
        body = 'Your takes are transcribed word by word on this device, for fillers, unclear words and '
            'the script check. Recordings are never uploaded.';
        actions = [
          TextButton(onPressed: () => _confirmRemove(context), child: const Text('Remove model')),
        ];
      case ModelPhase.downloading:
        title = 'Downloading speech model';
        body = '$progress. You can keep practising meanwhile.';
        actions = [OutlinedButton(onPressed: model.pause, child: const Text('Pause'))];
      case ModelPhase.paused:
        title = 'Speech model download paused';
        body = '$progress downloaded. Resume to finish; nothing is lost.';
        actions = [
          TextButton(onPressed: () => _confirmRemove(context), child: const Text('Cancel download')),
          FilledButton.tonal(onPressed: () => unawaited(model.download()), child: const Text('Resume')),
        ];
      case ModelPhase.failed:
        title = 'Speech model download stopped';
        body = '${status.error ?? 'The download stopped.'} $progress downloaded so far.';
        actions = [
          TextButton(onPressed: () => _confirmRemove(context), child: const Text('Cancel download')),
          FilledButton.tonal(onPressed: () => unawaited(model.download()), child: const Text('Try again')),
        ];
      case ModelPhase.absent:
      case ModelPhase.unsupported:
        title = 'Speech analysis: preview';
        body = 'Pauses and timing are measured from your recording, but words are sample text. Download '
            'the English speech model ($size, one time) for a real transcript, fillers and word feedback. '
            'It runs on this device, works offline, and your recordings are never uploaded.';
        actions = [
          if (status.phase == ModelPhase.absent)
            FilledButton.tonal(
              onPressed: () => unawaited(model.download()),
              child: Text('Download ($size)'),
            ),
        ];
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2, right: 16),
                child: Icon(
                  status.phase == ModelPhase.installed ? Icons.record_voice_over_rounded : Icons.graphic_eq_rounded,
                  color: context.colors.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.titleMedium),
                    const SizedBox(height: 4),
                    Text(body, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                    if (status.phase == ModelPhase.downloading || status.phase == ModelPhase.paused || status.phase == ModelPhase.failed) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(value: status.fraction, borderRadius: BorderRadius.circular(4)),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      status.phase == ModelPhase.installed
                          ? '${model.spec.name} · ${model.spec.credit}'
                          : 'Downloaded from Hugging Face over HTTPS; no audio or personal data is sent. Wi-Fi recommended.',
                      style: muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [for (final a in actions) Padding(padding: const EdgeInsets.only(left: 8), child: a)],
              ),
            ),
        ],
      ),
    );
  }
}
