import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/content_library.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../../services/analysis/script_markup.dart';
import '../../services/audio/recording_controller.dart';
import '../../services/audio/reference_voice.dart';
import '../../services/audio/voices/voice_library.dart';
import '../recording/recorder_panel.dart';
import 'accent_widgets.dart';
import 'script_view.dart';

/// Shadowing: listen to the reference, then echo it (or speak along).
class DrillSessionScreen extends StatefulWidget {
  const DrillSessionScreen({super.key, required this.drillId});
  final String drillId;

  @override
  State<DrillSessionScreen> createState() => _DrillSessionScreenState();
}

class _DrillSessionScreenState extends State<DrillSessionScreen> {
  late final Drill? _drill = ContentLibrary.drill(widget.drillId);
  late final List<ScriptToken> _tokens = _drill == null ? const [] : ScriptMarkup.parse(_drill.text);
  final _voice = ReferenceVoice();
  late final _recorder = RecordingController(appState.audioStore);
  late bool _shadowAlong = appState.settings.value.shadowAlong;

  VoiceChoice get _voiceChoice => appState.voiceFor(appState.settings.value.accent);

  @override
  void initState() {
    super.initState();
    final d = _drill;
    // A downloaded voice makes its first sentence now, so Listen is instant.
    if (d != null) {
      ReferenceVoice.prepare(
        tokens: [for (final t in _tokens) t.text],
        speakable: ScriptMarkup.speakableText(d.text),
        targetWpm: d.targetWpm,
        voice: _voiceChoice,
      );
    }
  }

  @override
  void dispose() {
    _voice.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _listen() async {
    final d = _drill!;
    if (_voice.speaking.value) {
      await _voice.stop();
      return;
    }
    await _voice.play(
      drillId: d.id,
      tokens: [for (final t in _tokens) t.text],
      speakable: ScriptMarkup.speakableText(d.text),
      accent: appState.settings.value.accent,
      targetWpm: d.targetWpm,
      voice: _voiceChoice,
    );
  }

  Duration get _maxDuration {
    final d = _drill!;
    final estimate = _tokens.length / d.targetWpm * 60;
    return Duration(seconds: (estimate * 2.5 + 6).clamp(20, 120).round());
  }

  Future<void> _onTake(RecordingResult take) async {
    final d = _drill!;
    final saved = await appState.completeTake(
      mode: PracticeMode.fromDrillKind(d.kind),
      take: take,
      title: d.title,
      category: d.category,
      refId: d.id,
      promptText: ScriptMarkup.plainText(d.text),
      drill: d,
    );
    if (mounted) context.pushReplacement(Routes.session(saved.id!));
  }

  @override
  Widget build(BuildContext context) {
    final d = _drill;
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This drill could not be found.')),
      );
    }
    final mode = PracticeMode.fromDrillKind(d.kind);
    final isPacing = d.kind == DrillKind.pacing;

    return Scaffold(
      appBar: AppBar(
        title: Text(d.title),
        actions: const [AccentChip()],
      ),
      body: PageBody(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TagChip(mode.label, color: context.echo.mode(mode), icon: EchoIcons.mode(mode)),
              TagChip(d.category, color: context.colors.onSurfaceVariant),
              DifficultyDots(d.difficulty),
            ],
          ),
          const SizedBox(height: 14),
          InfoBanner(
            icon: Icons.center_focus_strong_rounded,
            title: d.focus,
            text: isPacing
                ? 'Aim for about ${d.targetWpm} words a minute. | is a breath, || is a full pause, bold words get extra stress.'
                : 'Tap an underlined word for its stress pattern. Listen first, then echo it back.',
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SignalBuilder2(
                    signal1: _voice.wordIndex,
                    signal2: appState.settings,
                    builder: (context, idx, settings, _) => ScriptView(
                      tokens: _tokens,
                      focusWords: d.focusWords,
                      accent: settings.accent,
                      activeIndex: idx,
                      showPauses: isPacing,
                      fontSize: isPacing ? 20 : 23,
                    ),
                  ),
                  if (d.source != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      '- ${d.source}',
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (d.focusWords.isNotEmpty) ...[
            const SizedBox(height: 12),
            SignalBuilder(
              signal: appState.settings,
              builder: (context, s, _) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in d.focusWords)
                    ActionChip(
                      label: Text('${f.word}  ·  ${f.stressFor(s.accent)}'),
                      onPressed: () => showFocusWordSheet(context, f, s.accent),
                    ),
                ],
              ),
            ),
          ],
          VoiceFallbackNote(voice: _voice),
          SignalBuilder(
            signal: appState.settings,
            builder: (context, s, _) {
              final canSpeak = ReferenceVoice.canSpeak(appState.voiceFor(s.accent));
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!canSpeak)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'Linux has no reference voice of its own. Download one in Settings > Reading voice, or read '
                        'the script aloud at a steady pace.',
                        style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _shadowAlong,
                    onChanged: canSpeak
                        ? (v) {
                            setState(() => _shadowAlong = v);
                            appState.updateSettings((s) => s.copyWith(shadowAlong: v));
                          }
                        : null,
                    title: const Text('Shadow along'),
                    subtitle: const Text(
                      'Speak at the same time as the voice. Use headphones so it isn\'t recorded.',
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: RecorderPanel(
        controller: _recorder,
        maxDuration: _maxDuration,
        idleHint: _shadowAlong ? 'Tap and speak along with the voice' : 'Listen, then tap and echo it',
        beforeStart: () async {
          await _voice.stop();
          if (_shadowAlong) await _listen();
        },
        onStopped: () => _voice.stop(),
        onTake: _onTake,
        trailing: SignalBuilder2(
          signal1: _voice.speaking,
          signal2: appState.settings,
          builder: (context, speaking, s, _) => FilledButton.tonalIcon(
            onPressed: ReferenceVoice.canSpeak(appState.voiceFor(s.accent)) ? _listen : null,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 14)),
            icon: ReadingIcon(voice: _voice, idle: Icons.volume_up_rounded),
            label: Text(speaking ? 'Stop' : 'Listen'),
          ),
        ),
      ),
    );
  }
}
