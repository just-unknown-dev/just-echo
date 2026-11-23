import 'dart:math';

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
import '../../services/audio/recording_controller.dart';
import '../recording/recorder_panel.dart';

/// Unscripted speaking for 2-3 minutes on a daily prompt.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key, this.promptId});
  final String? promptId;

  static const target = Duration(minutes: 2);
  static const limit = Duration(minutes: 3);

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  late JournalPrompt _prompt =
      ContentLibrary.prompt(widget.promptId) ?? ContentLibrary.promptForDay(appState.now());
  late final _recorder = RecordingController(appState.audioStore);
  final _rnd = Random();

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  void _shuffle() {
    final prompts = ContentLibrary.prompts;
    JournalPrompt next;
    do {
      next = prompts[_rnd.nextInt(prompts.length)];
    } while (next.id == _prompt.id && prompts.length > 1);
    setState(() => _prompt = next);
  }

  Future<void> _onTake(RecordingResult take) async {
    final saved = await appState.completeTake(
      mode: PracticeMode.journal,
      take: take,
      title: _prompt.text,
      category: _prompt.category,
      refId: _prompt.id,
      promptText: _prompt.text,
    );
    if (mounted) context.pushReplacement(Routes.session(saved.id!));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.echo.mode(PracticeMode.journal);
    return Scaffold(
      appBar: AppBar(title: const Text('Voice journal')),
      body: SignalBuilder(
        signal: _recorder.phase,
        builder: (context, phase, _) {
          final recording = phase == RecordingPhase.recording;
          return PageBody(
            children: [
              Card(
                color: c.withValues(alpha: 0.09),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TagChip(_prompt.category, color: c, icon: Icons.auto_stories_rounded),
                          const Spacer(),
                          if (!recording)
                            IconButton(
                              tooltip: 'Different prompt',
                              onPressed: _shuffle,
                              icon: const Icon(Icons.shuffle_rounded),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          _prompt.text,
                          key: ValueKey(_prompt.id),
                          style: context.text.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No script. Speak freely for 2-3 minutes. If you lose your thread, keep going: '
                        'recovering smoothly is the skill.',
                        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_prompt.nudges.isNotEmpty)
                SignalBuilder(
                  signal: _recorder.elapsedMs,
                  builder: (context, ms, _) {
                    // Rotate nudges every 35 seconds while recording.
                    final i = recording ? (ms ~/ 35000) % _prompt.nudges.length : 0;
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: InfoBanner(
                        key: ValueKey(i),
                        icon: Icons.question_answer_outlined,
                        title: recording ? 'Keep going' : 'If you get stuck',
                        text: recording ? _prompt.nudges[i] : _prompt.nudges.join('\n'),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: RecorderPanel(
        controller: _recorder,
        maxDuration: JournalScreen.limit,
        targetDuration: JournalScreen.target,
        minDurationMs: 3000,
        idleHint: 'Ring fills at 2 min, stops at 3',
        recordingHint: 'Tap when you\'re done',
        onTake: _onTake,
      ),
    );
  }
}
