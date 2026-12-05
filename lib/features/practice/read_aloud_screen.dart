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

/// Read aloud: a random paragraph to read cold, any time. Shuffle for a new
/// one, filter by difficulty, or listen to it first.
class ReadAloudScreen extends StatefulWidget {
  const ReadAloudScreen({super.key, this.paragraphId});

  /// A specific paragraph (from "Try again"); otherwise one is picked at random.
  final String? paragraphId;

  @override
  State<ReadAloudScreen> createState() => _ReadAloudScreenState();
}

class _ReadAloudScreenState extends State<ReadAloudScreen> {
  /// Remembered while the app is open, so "New paragraph" keeps the filter.
  static Difficulty? _lastDifficulty;

  /// How many recent paragraphs to skip when picking a new one.
  static const _recentToAvoid = 30;

  final _voice = ReferenceVoice();
  late final _recorder = RecordingController(appState.audioStore);
  Difficulty? _difficulty = _lastDifficulty;
  late Drill _paragraph = _initial();
  late List<ScriptToken> _tokens = ScriptMarkup.parse(_paragraph.text);

  VoiceChoice get _voiceChoice => appState.voiceFor(appState.settings.value.accent);

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  /// A downloaded voice makes the paragraph's first sentence now, so Listen
  /// is instant.
  void _prepare() => ReferenceVoice.prepare(
    tokens: [for (final t in _tokens) t.text],
    speakable: ScriptMarkup.speakableText(_paragraph.text),
    targetWpm: _paragraph.targetWpm,
    voice: _voiceChoice,
  );

  @override
  void dispose() {
    _voice.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Drill _initial() {
    final requested = ContentLibrary.drill(widget.paragraphId);
    if (requested != null && requested.kind == DrillKind.reading) return requested;
    return ContentLibrary.randomParagraph(difficulty: _difficulty, avoid: _recentIds());
  }

  Set<String> _recentIds() => {
    for (final s in appState.sessions.value.where((s) => s.mode == PracticeMode.reading).take(_recentToAvoid))
      if (s.refId != null) s.refId!,
  };

  Future<void> _shuffle() async {
    await _voice.stop();
    final next = ContentLibrary.randomParagraph(
      difficulty: _difficulty,
      avoid: {..._recentIds(), _paragraph.id},
    );
    setState(() {
      _paragraph = next;
      _tokens = ScriptMarkup.parse(next.text);
    });
    _prepare();
  }

  Future<void> _setDifficulty(Difficulty? d) async {
    _lastDifficulty = d;
    setState(() => _difficulty = d);
    // Keep the current paragraph if it already fits the filter.
    if (d != null && _paragraph.difficulty != d) await _shuffle();
  }

  Future<void> _listen() async {
    if (_voice.speaking.value) {
      await _voice.stop();
      return;
    }
    final p = _paragraph;
    await _voice.play(
      drillId: p.id,
      tokens: [for (final t in _tokens) t.text],
      speakable: ScriptMarkup.speakableText(p.text),
      accent: appState.settings.value.accent,
      targetWpm: p.targetWpm,
      voice: _voiceChoice,
    );
  }

  /// Room for a slow first read plus a restart or two.
  Duration get _maxDuration {
    final estimate = _tokens.length / _paragraph.targetWpm * 60;
    return Duration(seconds: (estimate * 2 + 10).clamp(30, 180).round());
  }

  Future<void> _onTake(RecordingResult take) async {
    final p = _paragraph;
    final saved = await appState.completeTake(
      mode: PracticeMode.reading,
      take: take,
      title: p.title,
      category: p.category,
      refId: p.id,
      promptText: p.text,
      drill: p,
    );
    if (mounted) context.pushReplacement(Routes.session(saved.id!));
  }

  @override
  Widget build(BuildContext context) {
    const mode = PracticeMode.reading;
    final p = _paragraph;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Random paragraph'),
        actions: const [AccentChip()],
      ),
      body: SignalBuilder(
        signal: _recorder.phase,
        builder: (context, phase, _) {
          // Don't swap the text out from under a recording.
          final busy = phase == RecordingPhase.starting || phase == RecordingPhase.recording;
          return PageBody(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final d in <Difficulty?>[null, ...Difficulty.values])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(d?.label ?? 'Any level'),
                          selected: _difficulty == d,
                          onSelected: busy ? null : (_) => _setDifficulty(d),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 10, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TagChip(p.category, color: context.echo.mode(mode), icon: EchoIcons.mode(mode)),
                                DifficultyDots(p.difficulty),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: busy ? null : _shuffle,
                            icon: const Icon(Icons.shuffle_rounded, size: 20),
                            label: const Text('New'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.title, style: context.text.titleMedium),
                            const SizedBox(height: 10),
                            SignalBuilder2(
                              signal1: _voice.wordIndex,
                              signal2: appState.settings,
                              builder: (context, idx, settings, _) => ScriptView(
                                key: ValueKey(p.id),
                                tokens: _tokens,
                                focusWords: p.focusWords,
                                accent: settings.accent,
                                activeIndex: idx,
                                fontSize: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              VoiceFallbackNote(voice: _voice),
              const SizedBox(height: 12),
              InfoBanner(
                icon: Icons.chrome_reader_mode_outlined,
                title: p.focus,
                text: 'Read it once in your head, then aloud. Rest briefly at each full stop '
                    'and aim for about ${p.targetWpm} words a minute.',
              ),
              if (p.focusWords.isNotEmpty) ...[
                const SizedBox(height: 12),
                SignalBuilder(
                  signal: appState.settings,
                  builder: (context, s, _) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in p.focusWords)
                        ActionChip(
                          label: Text('${f.word}  ·  ${f.stressFor(s.accent)}'),
                          onPressed: () => showFocusWordSheet(context, f, s.accent),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: RecorderPanel(
        controller: _recorder,
        maxDuration: _maxDuration,
        idleHint: 'Tap and read the paragraph aloud',
        beforeStart: () => _voice.stop(),
        onStopped: () => _voice.stop(),
        onTake: _onTake,
        trailing: SignalBuilder2(
          signal1: _voice.speaking,
          signal2: appState.settings,
          builder: (context, speaking, s, _) => FilledButton.tonalIcon(
            onPressed: ReferenceVoice.canSpeak(appState.voiceFor(s.accent)) ? _listen : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            icon: ReadingIcon(voice: _voice, idle: Icons.volume_up_rounded),
            label: Text(speaking ? 'Stop' : 'Listen'),
          ),
        ),
      ),
    );
  }
}
