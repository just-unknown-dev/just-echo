import 'package:material_ui/material_ui.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/services.dart';
import '../../core/theme.dart';
import '../../data/models/content.dart';
import '../../services/audio/reference_voice.dart';

/// App bar chip showing the target accent. Tap it to pick another.
class AccentChip extends StatelessWidget {
  const AccentChip({super.key});

  @override
  Widget build(BuildContext context) => SignalBuilder(
    signal: appState.settings,
    builder: (context, s, _) => MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        for (final a in Accent.values)
          MenuItemButton(
            leadingIcon: SizedBox(width: 20, child: a == s.accent ? const Icon(Icons.check_rounded, size: 20) : null),
            onPressed: () => appState.updateSettings((x) => x.copyWith(accent: a)),
            child: Text(a.label),
          ),
      ],
      builder: (context, controller, _) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ActionChip(
          avatar: const Icon(Icons.public_rounded, size: 18),
          label: Text(s.accent.short),
          tooltip: 'Change accent',
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    ),
  );
}

/// The icon of a button that plays the reference reading: [idle], a stop
/// sign while it plays, or a spinner while a downloaded voice gets ready.
class ReadingIcon extends StatelessWidget {
  const ReadingIcon({super.key, required this.voice, required this.idle, this.size = 20});
  final ReferenceVoice voice;
  final IconData idle;
  final double size;

  @override
  Widget build(BuildContext context) => SignalBuilder2(
    signal1: voice.speaking,
    signal2: voice.preparing,
    builder: (context, speaking, preparing, _) => preparing
        ? SizedBox.square(
            dimension: size,
            child: const Padding(padding: EdgeInsets.all(2), child: CircularProgressIndicator(strokeWidth: 2)),
          )
        : Icon(speaking ? Icons.stop_rounded : idle, size: size),
  );
}

/// Says so when the device has no voice for the chosen accent and the
/// closest one read instead.
class VoiceFallbackNote extends StatelessWidget {
  const VoiceFallbackNote({super.key, required this.voice});
  final ReferenceVoice voice;

  @override
  Widget build(BuildContext context) => SignalBuilder2(
    signal1: voice.voiceFallback,
    signal2: appState.settings,
    builder: (context, fallback, s, _) {
      if (fallback == null || fallback.asked != s.accent) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.record_voice_over_outlined, size: 18, color: context.colors.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'This device has no ${fallback.asked.label} voice, so a ${fallback.used.label} voice read it. '
                "You can add one in your device's text-to-speech or speech settings"
                '${appState.voices.offersPacksFor(fallback.asked) ? ', or download one in Settings > Reading voice' : ''}.',
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    },
  );
}
