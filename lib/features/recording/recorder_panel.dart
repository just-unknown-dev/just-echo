import 'package:material_ui/material_ui.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../core/record_button.dart';
import '../../core/theme.dart';
import '../../core/waveforms.dart';
import '../../core/widgets.dart';
import '../../services/analysis/text_utils.dart';
import '../../services/audio/recording_controller.dart';

/// Record button, timer and live waveform, shared by every practice mode.
/// Place it in `Scaffold.bottomNavigationBar`.
///
/// Handles permission problems and short takes; hands a finished take to
/// [onTake], which analyses it and navigates to the results.
class RecorderPanel extends StatefulWidget {
  const RecorderPanel({
    super.key,
    required this.controller,
    required this.onTake,
    this.maxDuration,
    this.targetDuration,
    this.countdown = false,
    this.minDurationMs = 1500,
    this.idleHint = 'Tap to start recording',
    this.recordingHint = 'Tap to stop',
    this.beforeStart,
    this.onStarted,
    this.onStopped,
    this.trailing,
  });

  /// Optional action to the right of the record button (e.g. "Listen").
  final Widget? trailing;

  final RecordingController controller;
  final Future<void> Function(RecordingResult take) onTake;

  /// Recording stops automatically at this length.
  final Duration? maxDuration;

  /// The progress ring fills toward this (defaults to [maxDuration]).
  final Duration? targetDuration;

  /// Show time remaining instead of time elapsed.
  final bool countdown;
  final int minDurationMs;
  final String idleHint;
  final String recordingHint;

  /// Runs right before recording starts (e.g. a 3-2-1 countdown).
  final Future<void> Function()? beforeStart;
  final VoidCallback? onStarted;
  final VoidCallback? onStopped;

  @override
  State<RecorderPanel> createState() => _RecorderPanelState();
}

class _RecorderPanelState extends State<RecorderPanel> {
  bool _analysing = false;
  bool _stopping = false;

  RecordingController get _c => widget.controller;

  Future<void> _toggle() async {
    if (_c.isRecording) {
      await _stop();
      return;
    }
    await widget.beforeStart?.call();
    if (!mounted) return;
    final ok = await _c.start(maxDuration: widget.maxDuration, onMaxReached: _stop);
    if (ok) widget.onStarted?.call();
  }

  Future<void> _stop() async {
    if (_stopping) return;
    _stopping = true;
    try {
      final take = await _c.stop();
      widget.onStopped?.call();
      if (take == null || !mounted) return;
      if (take.durationMs < widget.minDurationMs) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That was a very short take. Give it another go.')),
        );
        return;
      }
      setState(() => _analysing = true);
      await widget.onTake(take);
    } finally {
      _stopping = false;
      if (mounted) setState(() => _analysing = false);
    }
  }

  @override
  Widget build(BuildContext context) => SignalConsumer(
    signals: [_c.phase, _c.elapsedMs, _c.levels],
    builder: (context, _) {
      final phase = _c.phase.value;
      final recording = phase == RecordingPhase.recording;
      final elapsed = _c.elapsedMs.value;
      final target = widget.targetDuration ?? widget.maxDuration;
      final shownMs = widget.countdown && widget.maxDuration != null
          ? (widget.maxDuration!.inMilliseconds - elapsed).clamp(0, 1 << 31)
          : elapsed;
      final progress = recording && target != null ? elapsed / target.inMilliseconds : null;

      final clock = widget.countdown && !recording && elapsed == 0 && widget.maxDuration != null
          ? formatClock(widget.maxDuration!.inMilliseconds)
          : formatClock(shownMs);
      final hint = _analysing
          ? 'Listening back...'
          : recording
              ? widget.recordingHint
              : widget.idleHint;

      // Docked bar: sits in Scaffold.bottomNavigationBar so the record
      // button is always in reach, whatever the length of the prompt.
      return Material(
        color: context.colors.surfaceContainerLow,
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.colors.outlineVariant))),
          child: SafeArea(
            top: false,
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (phase == RecordingPhase.denied)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InfoBanner(
                          icon: Icons.mic_off_rounded,
                          color: context.echo.warning,
                          title: 'Microphone access needed',
                          text: 'Allow microphone access for Just Echo in your device or browser settings, '
                              'then tap the button again. Recordings stay on this device.',
                        ),
                      ),
                    if (phase == RecordingPhase.error && _c.errorMessage.value != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InfoBanner(
                          icon: Icons.error_outline_rounded,
                          color: context.colors.error,
                          title: 'Recording problem',
                          text: _c.errorMessage.value!,
                        ),
                      ),
                    LiveWaveform(
                      levels: _c.levels.value,
                      height: 40,
                      color: recording ? const Color(0xFFE5484D) : context.colors.primary,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                clock,
                                style: context.text.headlineSmall?.copyWith(
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                  color: recording && widget.countdown && shownMs <= 10000
                                      ? context.echo.warning
                                      : (recording ? context.colors.onSurface : context.colors.onSurfaceVariant),
                                ),
                              ),
                              Text(
                                hint,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        RecordButton(
                          size: 66,
                          recording: recording,
                          busy: _analysing || phase == RecordingPhase.starting,
                          progress: progress,
                          onPressed: _toggle,
                        ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: widget.trailing ?? const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
