import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The big round record/stop button, with a breathing halo while recording
/// and an optional progress ring (e.g. the ELI5 countdown).
class RecordButton extends StatefulWidget {
  const RecordButton({
    super.key,
    required this.recording,
    required this.onPressed,
    this.size = 92,
    this.progress,
    this.busy = false,
    this.label,
  });

  final bool recording;
  final VoidCallback? onPressed;
  final double size;

  /// 0..1 ring around the button; null hides it.
  final double? progress;
  final bool busy;
  final String? label;

  @override
  State<RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<RecordButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didUpdateWidget(RecordButton old) {
    super.didUpdateWidget(old);
    if (widget.recording && !_pulse.isAnimating) _pulse.repeat(reverse: true);
    if (!widget.recording && _pulse.isAnimating) _pulse.stop();
  }

  @override
  void initState() {
    super.initState();
    if (widget.recording) _pulse.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFE5484D);
    final color = widget.recording ? red : context.colors.primary;
    final outer = widget.size + 36;

    return Semantics(
      button: true,
      label: widget.label ?? (widget.recording ? 'Stop recording' : 'Start recording'),
      child: SizedBox(
        width: outer,
        height: outer,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final t = widget.recording ? _pulse.value : 0.0;
                return Container(
                  width: widget.size + 8 + 28 * t,
                  height: widget.size + 8 + 28 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: widget.recording ? 0.16 * (1 - t * 0.5) : 0.1),
                  ),
                );
              },
            ),
            if (widget.progress != null)
              SizedBox(
                width: widget.size + 14,
                height: widget.size + 14,
                child: CircularProgressIndicator(
                  value: widget.progress!.clamp(0.0, 1.0),
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  color: color,
                  backgroundColor: context.colors.outlineVariant,
                ),
              ),
            Material(
              color: color,
              shape: const CircleBorder(),
              elevation: 0,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.busy ? null : widget.onPressed,
                child: SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: Center(
                    child: widget.busy
                        ? SizedBox(
                            width: widget.size * 0.32,
                            height: widget.size * 0.32,
                            child: const CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                          )
                        : AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: widget.recording
                                ? Container(
                                    key: const ValueKey('stop'),
                                    width: widget.size * 0.3,
                                    height: widget.size * 0.3,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  )
                                : Icon(
                                    Icons.mic_rounded,
                                    key: const ValueKey('mic'),
                                    color: Colors.white,
                                    size: widget.size * 0.42,
                                  ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
