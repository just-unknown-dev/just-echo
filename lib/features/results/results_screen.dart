import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../app/router.dart';
import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/waveforms.dart';
import '../../core/widgets.dart';
import '../../data/content_library.dart';
import '../../data/models/analysis.dart';
import '../../data/models/session.dart';
import '../../services/analysis/asr/speech_model_manager.dart';
import '../../services/analysis/script_markup.dart';
import '../../services/analysis/text_utils.dart';
import '../../services/audio/playback_controller.dart';
import '../../services/audio/reference_voice.dart';
import '../../services/coach/smart/smart_tips_prompt.dart';
import '../../services/coach/smart/smart_tips_service.dart';
import '../practice/accent_widgets.dart';
import 'coach_section.dart';
import 'transcript_views.dart';

/// Playback with highlights, transcript and coaching for one session.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late final PracticeSession? _session = appState.sessionById(widget.sessionId);
  final _player = PlaybackController();
  final _reference = ReferenceVoice();
  bool _audioAvailable = false;
  bool _audioChecked = false;
  int? _selectedMs;
  Set<MarkerType> _hidden = {};

  @override
  void initState() {
    super.initState();
    _loadAudio();
  }

  Future<void> _loadAudio() async {
    final s = _session;
    if (s == null) return;
    final store = appState.audioStore;
    final ok = await store.exists(s.audioRef) &&
        await _player.load(store.sourceFor(s.audioRef!), knownDuration: s.duration);
    if (mounted) {
      setState(() {
        _audioAvailable = ok;
        _audioChecked = true;
      });
    }
  }

  @override
  void dispose() {
    _player.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _jumpTo(int ms) {
    setState(() => _selectedMs = ms);
    if (_audioAvailable) _player.playFrom(Duration(milliseconds: ms));
  }

  void _seek(int ms) {
    if (_audioAvailable) _player.seek(Duration(milliseconds: ms));
  }

  void _tryAgain() {
    final s = _session!;
    final route = switch (s.mode) {
      PracticeMode.pronunciation || PracticeMode.pacing => s.refId == null ? null : Routes.drill(s.refId!),
      PracticeMode.eli5 => s.refId != null ? Routes.eli5Topic(s.refId!) : Routes.eli5Custom(s.title),
      PracticeMode.journal => Routes.journal(promptId: s.refId),
      PracticeMode.reading => Routes.read(id: s.refId),
    };
    if (route != null) context.pushReplacement(route);
  }

  /// Read aloud: straight on to a different paragraph.
  void _nextParagraph() => context.pushReplacement(Routes.read());

  void _done() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.today);
    }
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this recording?'),
        content: const Text('The audio and its feedback will be removed from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _player.stop();
    await appState.deleteSession(_session!);
    if (mounted) _done();
  }

  Future<void> _playOriginal() async {
    final drill = ContentLibrary.drill(_session?.refId);
    if (drill == null) return;
    if (_reference.speaking.value) {
      await _reference.stop();
      return;
    }
    await _player.pause();
    await _reference.play(
      drillId: drill.id,
      tokens: [for (final t in ScriptMarkup.parse(drill.text)) t.text],
      speakable: ScriptMarkup.speakableText(drill.text),
      accent: _session!.accent,
      targetWpm: drill.targetWpm,
      voice: appState.voiceFor(_session.accent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    final a = s?.analysis;
    if (s == null || a == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          title: 'Session not found',
          message: 'It may have been deleted.',
        ),
      );
    }

    final markers = a.markers.where((m) => !_hidden.contains(m.type)).toList();
    final noSpeech = a.words.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.mode.label),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete') _delete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Delete recording')),
            ],
          ),
        ],
      ),
      body: AdaptivePageBody(
        builder: (context, wide) => (
          top: [
            if (a.isPreview)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: _PreviewBanner(),
              ),
          ],
          start: [
            _ScoreHeader(session: s, analysis: a),
            const SectionHeader('Highlight reel'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SignalBuilder(
                      signal: _player.position,
                      builder: (context, pos, _) => MarkerWaveform(
                        levels: s.levels,
                        levelIntervalMs: s.levelIntervalMs,
                        durationMs: s.durationMs,
                        positionMs: pos.inMilliseconds,
                        markers: markers,
                        selectedMs: _selectedMs,
                        onSeek: _audioAvailable ? _seek : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _PlayerControls(
                      player: _player,
                      durationMs: s.durationMs,
                      enabled: _audioAvailable,
                    ),
                    if (_audioChecked && !_audioAvailable)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          appState.audioStore.persistsAudio
                              ? "The audio isn't on this device. Recordings stay on the device that made them."
                              : 'In the web version, audio is kept only until the page is reloaded. Feedback is saved.',
                          style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                        ),
                      ),
                    if (s.mode.isScripted && ReferenceVoice.canSpeak(appState.voiceFor(s.accent))) ...[
                      const Divider(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: SignalBuilder(
                              signal: _reference.speaking,
                              builder: (context, speaking, _) => OutlinedButton.icon(
                                onPressed: _playOriginal,
                                icon: ReadingIcon(
                                  voice: _reference,
                                  idle: Icons.record_voice_over_outlined,
                                  size: 18,
                                ),
                                label: Text(speaking ? 'Stop' : 'Play original'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: _audioAvailable
                                  ? () async {
                                      await _reference.stop();
                                      await _player.seek(Duration.zero);
                                      await _player.play();
                                    }
                                  : null,
                              icon: const Icon(Icons.person_outline_rounded),
                              label: const Text('Play mine'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (a.markers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _MarkerLegend(
                        markers: a.markers,
                        hidden: _hidden,
                        onToggle: (t) => setState(() {
                          _hidden = {..._hidden};
                          if (!_hidden.remove(t)) _hidden.add(t);
                        }),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!noSpeech && s.mode.isScripted && a.script.isNotEmpty) ...[
              const SectionHeader('Script check'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: ScriptComparisonView(results: a.script, onTapWord: _jumpTo),
                ),
              ),
            ],
            if (!noSpeech) ...[
              SectionHeader(s.mode.isScripted ? 'What we heard' : 'Transcript'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: SignalBuilder(
                    signal: _player.position,
                    builder: (context, pos, _) => TranscriptView(
                      words: a.words,
                      positionMs: _player.playing.value ? pos.inMilliseconds : -1,
                      onTapWord: _jumpTo,
                    ),
                  ),
                ),
              ),
            ],
            if (markers.isNotEmpty) ...[
              SectionHeader('Moments (${markers.length})'),
              Card(
                child: Column(
                  children: [
                    for (final m in markers.take(40)) _MomentTile(marker: m, onTap: () => _jumpTo(m.atMs)),
                  ],
                ),
              ),
            ],
          ],
          end: [
            _CoachingColumn(
              sessionId: widget.sessionId,
              tips: a.tips,
              onJump: _audioAvailable ? _jumpTo : null,
              // Beside the score card on wide screens, so no gap above.
              firstHeaderTop: wide ? 0 : 28,
            ),
          ],
          bottom: const [],
          narrow: null,
        ),
      ),
      bottomNavigationBar: _ActionBar(
        onNextParagraph: s.mode == PracticeMode.reading ? _nextParagraph : null,
        onTryAgain: _tryAgain,
        onDone: _done,
      ),
    );
  }
}

/// Docked next-step buttons, so they stay in reach however long the results are.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.onNextParagraph, required this.onTryAgain, required this.onDone});
  final VoidCallback? onNextParagraph;
  final VoidCallback onTryAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return Material(
      color: context.colors.surfaceContainerLow,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.colors.outlineVariant))),
        child: SafeArea(
          top: false,
          child: ContentWidth(
            child: Padding(
              padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 12, wide ? 24 : 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (onNextParagraph != null) ...[
                    FilledButton.tonalIcon(
                      onPressed: onNextParagraph,
                      icon: const Icon(Icons.shuffle_rounded),
                      label: const Text('New paragraph'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onTryAgain,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Try again'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: FilledButton(onPressed: onDone, child: const Text('Done'))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({required this.session, required this.analysis});
  final PracticeSession session;
  final SpeechAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final m = analysis.metrics;
    final hasWords = analysis.words.isNotEmpty;
    final tiles = <Widget>[
      MetricTile(
        label: 'Pace',
        value: hasWords ? '${m.wpm}' : '-',
        unit: 'wpm',
        hint: 'Target ~${m.targetWpm ?? 140}',
        icon: Icons.speed_rounded,
      ),
      if (!session.mode.isShadowing)
        MetricTile(
          label: 'Fillers',
          value: m.fillersPerMinute.toStringAsFixed(1),
          unit: '/min',
          hint: '${m.fillerCount} total',
          icon: Icons.chat_bubble_outline_rounded,
          color: context.echo.marker(MarkerType.filler),
        ),
      if (m.accuracy != null)
        MetricTile(
          label: 'Script accuracy',
          value: '${m.accuracy}',
          unit: '%',
          icon: Icons.spellcheck_rounded,
          color: context.echo.mode(session.mode),
        ),
      if (m.pauseTargets != null && m.pauseTargets! > 0)
        MetricTile(
          label: session.mode == PracticeMode.reading ? 'Full-stop pauses' : 'Pauses landed',
          value: '${m.pauseHits ?? 0}/${m.pauseTargets}',
          icon: Icons.pause_circle_outline_rounded,
          color: context.echo.marker(MarkerType.pause),
        ),
      MetricTile(
        label: 'Freezes',
        value: '${m.freezeCount}',
        hint: m.longestPauseMs > 0 ? 'Longest ${formatSeconds(m.longestPauseMs)}' : 'No long pauses',
        icon: Icons.ac_unit_rounded,
        color: context.echo.marker(MarkerType.freeze),
      ),
      if (m.jargonCount != null)
        MetricTile(
          label: 'Jargon',
          value: '${m.jargonCount}',
          hint: m.jargonCount == 0 ? 'Plain and simple' : 'terms to simplify',
          icon: Icons.school_outlined,
          color: context.echo.marker(MarkerType.jargon),
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ScoreRing(score: m.overallScore, size: 92, label: 'score'),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(session.title, style: context.text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      Text(
                        analysis.headline,
                        style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (hasWords) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  _SubScore('Clarity', m.clarityScore),
                  _SubScore('Flow', m.flowScore),
                  _SubScore('Pace', m.paceScore),
                ],
              ),
              const SizedBox(height: 14),
              MetricGrid(children: tiles),
            ],
          ],
        ),
      ),
    );
  }
}

class _SubScore extends StatelessWidget {
  const _SubScore(this.label, this.value);
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Shrinks rather than overflows with large text sizes.
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text('$value', style: context.text.labelLarge),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 6,
              color: ScoreRing.colorFor(context, value),
              backgroundColor: context.colors.outlineVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

class _PlayerControls extends StatelessWidget {
  const _PlayerControls({required this.player, required this.durationMs, required this.enabled});
  final PlaybackController player;
  final int durationMs;
  final bool enabled;

  static const _speeds = [1.0, 0.75, 1.25];

  @override
  Widget build(BuildContext context) => SignalConsumer(
    signals: [player.playing, player.position, player.speed],
    builder: (context, _) {
      final playing = player.playing.value;
      final pos = player.position.value.inMilliseconds;
      final speed = player.speed.value;
      return Row(
        children: [
          IconButton.filled(
            onPressed: enabled ? player.toggle : null,
            icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            iconSize: 30,
            tooltip: playing ? 'Pause' : 'Play',
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: enabled ? () => player.seek(player.position.value - const Duration(seconds: 5)) : null,
            icon: const Icon(Icons.replay_5_rounded),
            tooltip: 'Back 5 seconds',
          ),
          const SizedBox(width: 4),
          Text(
            '${formatClock(pos)} / ${formatClock(durationMs)}',
            style: context.text.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const Spacer(),
          TextButton(
            onPressed: enabled
                ? () => player.setSpeed(_speeds[(_speeds.indexOf(speed) + 1) % _speeds.length])
                : null,
            child: Text('${speed == speed.roundToDouble() ? speed.toInt() : speed}x'),
          ),
        ],
      );
    },
  );
}

class _MarkerLegend extends StatelessWidget {
  const _MarkerLegend({required this.markers, required this.hidden, required this.onToggle});
  final List<SpeechMarker> markers;
  final Set<MarkerType> hidden;
  final ValueChanged<MarkerType> onToggle;

  @override
  Widget build(BuildContext context) {
    final counts = <MarkerType, int>{};
    for (final m in markers) {
      counts[m.type] = (counts[m.type] ?? 0) + 1;
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in MarkerType.values)
          if (counts[t] != null)
            FilterChip(
              showCheckmark: false,
              selected: !hidden.contains(t),
              onSelected: (_) => onToggle(t),
              avatar: CircleAvatar(radius: 5, backgroundColor: context.echo.marker(t)),
              label: Text('${t.label} ${counts[t]}'),
              visualDensity: VisualDensity.compact,
            ),
      ],
    );
  }
}

class _MomentTile extends StatelessWidget {
  const _MomentTile({required this.marker, required this.onTap});
  final SpeechMarker marker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.echo.marker(marker.type);
    final detail = marker.type == MarkerType.freeze || marker.type == MarkerType.pause
        ? (marker.detail == null ? null : 'After "${marker.detail}"')
        : marker.detail;
    return ListTile(
      onTap: onTap,
      dense: true,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: c.withValues(alpha: 0.15),
        child: Icon(EchoIcons.marker(marker.type), size: 17, color: c),
      ),
      title: Text('${marker.type.label} · ${marker.label}', style: context.text.titleSmall),
      subtitle: detail == null
          ? null
          : Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.bodySmall),
      trailing: Text(
        formatClock(marker.atMs),
        style: context.text.labelLarge?.copyWith(
          color: context.colors.primary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// The coaching for a take: personal tips from the on-device language model
/// (when there are any, or they're being written), then the Recovery coach.
/// [firstHeaderTop] is the gap above whichever header comes first.
class _CoachingColumn extends StatelessWidget {
  const _CoachingColumn({required this.sessionId, required this.tips, this.onJump, this.firstHeaderTop = 28});

  final int sessionId;

  /// The rule-based coach's tips.
  final List<CoachTip> tips;
  final ValueChanged<int>? onJump;
  final double firstHeaderTop;

  @override
  Widget build(BuildContext context) {
    Widget column(Widget? personal) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (personal != null) ...[SectionHeader('Personal tips', top: firstHeaderTop), personal],
        SectionHeader('Recovery coach', top: personal == null ? firstHeaderTop : 28),
        CoachSection(tips: tips, onJump: onJump),
      ],
    );
    final service = appState.smartTips;
    if (service == null) return column(null);
    return SignalConsumer(
      signals: [appState.sessions, appState.settings, service.jobs, service.model.status],
      builder: (context, _) => column(_personalTips(context, service)),
    );
  }

  /// Progress while the model works, the tips once written, and an offer for
  /// takes that never had them (recorded before smart tips were on). Null
  /// where smart tips aren't set up, or for takes they don't apply to.
  Widget? _personalTips(BuildContext context, SmartTipsService service) {
    final s = appState.sessionById(sessionId);
    final a = s?.analysis;
    if (s == null || a == null) return null;
    final job = service.jobs.value[sessionId];
    final muted = context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);

    if (job == null && a.smartTipsBy != null) {
      if (a.smartTips.isEmpty) {
        return Text('Smart tips had nothing to add for this take; the coach tips below cover it.', style: muted);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CoachSection(tips: a.smartTips, onJump: onJump, smart: true),
          Text(
            'Written on this device by ${a.smartTipsBy} from the words it heard. AI can get things wrong, so '
            'trust your own ear too.',
            style: muted,
          ),
        ],
      );
    }

    switch (job?.phase) {
      case SmartTipsPhase.queued:
      case SmartTipsPhase.running:
        final running = job!.phase == SmartTipsPhase.running;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Writing personal tips…', style: context.text.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        running
                            ? 'The AI model on this device is reading what you said. It takes a minute or so; '
                                  'you can leave this screen.'
                            : 'Waiting for another take to finish first.',
                        style: muted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case SmartTipsPhase.failed:
        return InfoBanner(
          icon: Icons.error_outline_rounded,
          color: context.colors.error,
          title: "Couldn't write personal tips",
          text: job!.error ?? 'Something went wrong.',
          action: TextButton.icon(
            onPressed: () => unawaited(appState.writeSmartTips(s)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
          ),
        );
      case null:
        if (!appState.smartTipsOn || SmartTipsPrompt.unavailableReason(s) != null) return null;
        return InfoBanner(
          icon: Icons.auto_awesome_outlined,
          title: 'Get personal tips for this take',
          text: 'The AI model on this device can read what you said and suggest one thing that worked and '
              'one part to say better.',
          action: TextButton(
            onPressed: () => unawaited(appState.writeSmartTips(s)),
            child: const Text('Write tips'),
          ),
        );
    }
  }
}

/// Explains preview results, and how to get real word feedback.
class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner();

  @override
  Widget build(BuildContext context) {
    final model = appState.speechModel;
    const measured = 'Timing, pauses and freezes come from your real recording.';
    Widget banner(String text, {Widget? action}) => InfoBanner(
      icon: Icons.science_outlined,
      color: context.echo.mode(PracticeMode.pacing),
      title: 'Preview analysis',
      text: text,
      action: action,
    );
    if (model == null) {
      return banner('$measured The words are sample text, so fillers and word feedback are illustrative. '
          'Real speech recognition runs in the Just Echo app on your phone or computer.');
    }
    return SignalBuilder(
      signal: model.status,
      builder: (context, status, _) => status.phase == ModelPhase.installed
          ? banner('$measured This take was analysed before the speech model was ready (or its recording '
              "couldn't be read), so its words are sample text. New takes get real word feedback.")
          : banner(
              '$measured The words are sample text, so fillers and word feedback are illustrative. '
              'Download the speech model for a real transcript; it runs on this device.',
              action: TextButton.icon(
                onPressed: () => context.push(Routes.settings),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Get the speech model'),
              ),
            ),
    );
  }
}
