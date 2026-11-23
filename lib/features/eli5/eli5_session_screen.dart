import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/content_library.dart';
import '../../data/models/analysis.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';
import '../../services/audio/recording_controller.dart';
import '../recording/recorder_panel.dart';

/// 60 seconds to explain a topic simply.
class Eli5SessionScreen extends StatefulWidget {
  const Eli5SessionScreen({super.key, this.topicId, this.customTitle, this.customJargon = const []});

  final String? topicId;
  final String? customTitle;
  final List<String> customJargon;

  static const limit = Duration(seconds: 60);

  @override
  State<Eli5SessionScreen> createState() => _Eli5SessionScreenState();
}

class _Eli5SessionScreenState extends State<Eli5SessionScreen> {
  late final Eli5Topic? _topic = ContentLibrary.topic(widget.topicId);
  late final _recorder = RecordingController(appState.audioStore);
  bool _showHint = false;
  int? _countdown;

  String get _title => _topic?.title ?? widget.customTitle ?? 'Your topic';
  List<String> get _jargon => _topic?.jargon ?? widget.customJargon;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _countIn() async {
    for (var i = 3; i >= 1; i--) {
      if (!mounted) return;
      setState(() => _countdown = i);
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    if (mounted) setState(() => _countdown = null);
  }

  Future<void> _onTake(RecordingResult take) async {
    final saved = await appState.completeTake(
      mode: PracticeMode.eli5,
      take: take,
      title: _title,
      category: _topic?.category ?? 'Your topic',
      refId: _topic?.id,
      promptText: _title,
      topicTitle: _title,
      topicJargon: _jargon,
    );
    if (mounted) context.pushReplacement(Routes.session(saved.id!));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.echo.mode(PracticeMode.eli5);
    return Scaffold(
      appBar: AppBar(title: const Text('Explain it simply')),
      bottomNavigationBar: RecorderPanel(
        controller: _recorder,
        maxDuration: Eli5SessionScreen.limit,
        countdown: true,
        idleHint: 'Tap when ready: 3, 2, 1, go!',
        recordingHint: 'Tap to finish early',
        beforeStart: _countIn,
        onTake: _onTake,
      ),
      body: Stack(
        children: [
          PageBody(
            children: [
              Card(
                color: c.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TagChip(_topic?.category ?? 'Your topic', color: c, icon: Icons.lightbulb_rounded),
                          if (_topic != null) ...[const SizedBox(width: 10), DifficultyDots(_topic.difficulty)],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(_title, style: context.text.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Explain it so a five-year-old would get it. You have 60 seconds.',
                        style: context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_topic != null)
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.tips_and_updates_outlined),
                        title: const Text('Need a nudge?'),
                        trailing: Icon(_showHint ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                        onTap: () => setState(() => _showHint = !_showHint),
                      ),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 200),
                        crossFadeState: _showHint ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                        firstChild: const SizedBox(width: double.infinity),
                        secondChild: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Text(_topic.analogyHint, style: context.text.bodyLarge),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_jargon.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Try not to say', style: context.text.labelLarge?.copyWith(color: context.colors.onSurfaceVariant)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final j in _jargon)
                      Chip(
                        avatar: Icon(Icons.block_rounded, size: 16, color: context.echo.marker(MarkerType.jargon)),
                        label: Text(j),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              const InfoBanner(
                icon: Icons.account_tree_outlined,
                title: 'A shape that works',
                text: 'What it is in one line, then an everyday comparison, then why it matters.',
              ),
            ],
          ),
          if (_countdown != null)
            Positioned.fill(
              child: ColoredBox(
                color: context.colors.surface.withValues(alpha: 0.85),
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_countdown),
                    tween: Tween(begin: 1.4, end: 1),
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutBack,
                    builder: (context, s, child) => Transform.scale(scale: s, child: child),
                    child: Text(
                      '$_countdown',
                      style: context.text.displaySmall?.copyWith(fontSize: 120, color: c),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
