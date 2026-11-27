import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/analysis/asr/speech_model_manager.dart';
import '../../services/coach/smart/device_check.dart';
import '../../services/coach/smart/smart_tips_service.dart';
import 'model_tile_layout.dart';

/// Settings entry for smart tips: the optional on-device language model.
///
/// Before offering the download it checks the device (memory, processor,
/// free storage). A device that can't run the model sees why, with its own
/// numbers, and the download button stays disabled.
class SmartTipsTile extends StatelessWidget {
  const SmartTipsTile({super.key, required this.state});

  final AppState state;

  static const _what = 'After Explain Like I\'m Five and Voice Journal takes, a small AI model on this device reads '
      'what you said and writes two personal tips: something that worked, and one part to say better, with a '
      'better way to say it.';

  @override
  Widget build(BuildContext context) {
    final service = state.smartTips;
    if (service == null) {
      return const ModelTileLayout(
        icon: Icons.auto_awesome_outlined,
        title: 'Smart tips',
        body: '${SmartTipsTile._what} They run in the Just Echo app on your phone or computer.',
      );
    }
    return _SmartTipsBody(state: state, service: service);
  }
}

class _SmartTipsBody extends StatefulWidget {
  const _SmartTipsBody({required this.state, required this.service});

  final AppState state;
  final SmartTipsService service;

  @override
  State<_SmartTipsBody> createState() => _SmartTipsBodyState();
}

class _SmartTipsBodyState extends State<_SmartTipsBody> {
  SmartTipsService get _service => widget.service;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    final phase = _service.model.status.value.phase;
    if (phase != ModelPhase.installed && phase != ModelPhase.downloading) unawaited(_check());
  }

  Future<DeviceReadiness?> _check() async {
    setState(() => _checking = true);
    try {
      return await _service.checkDevice();
    } catch (e) {
      debugPrint('Device check failed: $e');
      return null;
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _download({required bool resume}) async {
    // Storage may have changed since the screen opened: check again first.
    final r = await _check();
    if (r != null && !r.canDownload) return;
    if (!resume && mounted) {
      final size = formatDownloadSize(_service.model.spec.totalBytes);
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Download smart tips?'),
          content: Text(
            'The AI model is $size, downloaded once from Hugging Face. Use Wi-Fi if you can: on mobile data it '
            'uses $size of your plan. It runs on this device afterwards, offline.'
            '${r?.fit == DeviceFit.slow ? '\n\n${r!.reasons.join(' ')}' : ''}',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text('Download ($size)')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await _service.model.download();
    // The point of downloading it is to use it.
    if (_service.installed) await widget.state.setSmartTips(true);
  }

  Future<void> _confirmRemove() async {
    final installed = _service.model.status.value.phase == ModelPhase.installed;
    final size = formatDownloadSize(_service.model.spec.totalBytes);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(installed ? 'Remove the smart tips model?' : 'Cancel the download?'),
        content: Text(
          installed
              ? 'New takes won\'t get personal tips. Tips already written stay with their takes. You can download '
                    'it again any time ($size).'
              : 'The ${formatDownloadSize(_service.model.status.value.receivedBytes)} downloaded so far will be '
                    'deleted.',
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
    if (ok ?? false) await widget.state.removeSmartTipsModel();
  }

  @override
  Widget build(BuildContext context) => SignalConsumer(
    signals: [
      _service.model.status,
      _service.readiness,
      _service.loadError,
      widget.state.settings,
      ?widget.state.speechModel?.status,
    ],
    builder: (context, _) => _buildFor(context, _service.model.status.value),
  );

  Widget _buildFor(BuildContext context, ModelStatus status) {
    final spec = _service.model.spec;
    final size = formatDownloadSize(spec.totalBytes);
    final progressText = '${formatDownloadSize(status.receivedBytes)} of $size';
    final readiness = _service.readiness.value;
    final blocked = readiness != null && !readiness.canDownload;
    final canStart = !_checking && readiness != null && !blocked;
    const source = 'Downloaded from Hugging Face over HTTPS; no audio or personal data is sent. Wi-Fi recommended.';

    final notices = <Widget>[];
    void addReadinessNotice() {
      if (_checking && readiness == null) {
        notices.add(const _Checking());
      } else if (readiness != null && readiness.fit != DeviceFit.ready) {
        notices.add(_ReadinessNotice(readiness: readiness, onCheckAgain: _checking ? null : _check));
      }
    }

    switch (status.phase) {
      case ModelPhase.installed:
        final speechReady = widget.state.speechModel?.status.value.phase == ModelPhase.installed;
        if (!speechReady) {
          notices.add(InfoBanner(
            icon: Icons.graphic_eq_rounded,
            color: context.echo.warning,
            title: 'Needs the speech model',
            text: 'Smart tips read what you said, so they need a real transcript. Download the speech model above '
                'too.',
          ));
        }
        final loadError = _service.loadError.value;
        if (loadError != null) {
          notices.add(InfoBanner(
            icon: Icons.error_outline_rounded,
            color: context.colors.error,
            title: "The AI model couldn't start",
            text: 'This device may not have enough free memory right now. Close other apps and try a new take. '
                '($loadError)',
          ));
        }
        return ModelTileLayout(
          icon: Icons.auto_awesome_rounded,
          title: 'Smart tips',
          body: '${SmartTipsTile._what} It starts after your results appear, works offline, and nothing you say leaves this '
              'device.',
          trailing: Switch(
            value: widget.state.settings.value.smartTips,
            onChanged: (on) => widget.state.setSmartTips(on),
          ),
          notices: notices,
          footnote: '${spec.name} · ${spec.credit}',
          actions: [TextButton(onPressed: _confirmRemove, child: const Text('Remove model'))],
        );
      case ModelPhase.downloading:
        return ModelTileLayout(
          icon: Icons.auto_awesome_outlined,
          title: 'Downloading smart tips',
          body: '$progressText. You can keep practising meanwhile.',
          progress: status.fraction,
          footnote: source,
          actions: [OutlinedButton(onPressed: _service.model.pause, child: const Text('Pause'))],
        );
      case ModelPhase.paused:
      case ModelPhase.failed:
        addReadinessNotice();
        final failed = status.phase == ModelPhase.failed;
        return ModelTileLayout(
          icon: Icons.auto_awesome_outlined,
          title: failed ? 'Smart tips download stopped' : 'Smart tips download paused',
          body: failed
              ? '${status.error ?? 'The download stopped.'} $progressText downloaded so far.'
              : '$progressText downloaded. Resume to finish; nothing is lost.',
          progress: status.fraction,
          notices: notices,
          footnote: source,
          actions: [
            TextButton(onPressed: _confirmRemove, child: const Text('Cancel download')),
            FilledButton.tonal(
              onPressed: canStart ? () => unawaited(_download(resume: true)) : null,
              child: Text(failed ? 'Try again' : 'Resume'),
            ),
          ],
        );
      case ModelPhase.absent:
      case ModelPhase.unsupported:
        addReadinessNotice();
        return ModelTileLayout(
          icon: Icons.auto_awesome_outlined,
          title: 'Smart tips (optional download)',
          body: '${SmartTipsTile._what} One-time download ($size). It runs offline, and nothing you say leaves this device.',
          notices: notices,
          footnote: source,
          actions: [
            FilledButton.tonal(
              onPressed: canStart ? () => unawaited(_download(resume: false)) : null,
              child: Text('Download ($size)'),
            ),
          ],
        );
    }
  }
}

class _Checking extends StatelessWidget {
  const _Checking();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
      const SizedBox(width: 10),
      Text('Checking this device…', style: context.text.bodySmall),
    ],
  );
}

/// Why this device can't run (or may struggle with) the model, with its
/// own memory and storage figures.
class _ReadinessNotice extends StatelessWidget {
  const _ReadinessNotice({required this.readiness, this.onCheckAgain});

  final DeviceReadiness readiness;
  final VoidCallback? onCheckAgain;

  @override
  Widget build(BuildContext context) {
    final specs = readiness.specs;
    final device = [
      if (specs.ramBytes != null) '${DeviceCheck.formatRam(specs.ramBytes!)} of memory',
      if (specs.freeStorageBytes != null) '${DeviceCheck.formatGigabytes(specs.freeStorageBytes!)} free storage',
    ];
    final details = [
      ...readiness.reasons,
      if (readiness.fit == DeviceFit.unsupported)
        'Smart tips need a 64-bit device with at least ${DeviceCheck.formatRam(DeviceCheck.minRamBytes)} of memory.',
      if (device.isNotEmpty) 'This device: ${device.join(', ')}.',
    ].join('\n\n');

    if (readiness.fit == DeviceFit.slow) {
      return InfoBanner(
        icon: Icons.speed_rounded,
        color: context.echo.warning,
        title: 'May be slow on this device',
        text: details,
      );
    }
    return InfoBanner(
      icon: Icons.warning_amber_rounded,
      color: context.colors.error,
      title: readiness.fixable ? 'Not enough free storage' : "This device can't run smart tips",
      text: details,
      action: readiness.fixable && onCheckAgain != null
          ? TextButton.icon(
              onPressed: onCheckAgain,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Check again'),
            )
          : null,
    );
  }
}
