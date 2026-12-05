import 'dart:async';

import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models/content.dart';
import '../../services/analysis/asr/speech_model_manager.dart';
import '../../services/audio/reference_voice.dart';
import '../../services/audio/voices/voice_catalog.dart';
import '../../services/audio/voices/voice_library.dart';
import 'model_tile_layout.dart';

/// Picks the voice that reads drills and paragraphs, for each accent, from
/// the device's own voices and free voices downloaded here.
class VoicesScreen extends StatefulWidget {
  const VoicesScreen({super.key});

  @override
  State<VoicesScreen> createState() => _VoicesScreenState();
}

class _VoicesScreenState extends State<VoicesScreen> {
  late Accent _accent = appState.settings.value.accent;
  final _preview = ReferenceVoice();

  /// The voice whose preview is playing (or being made).
  String? _previewing;

  /// The radio value for automatic.
  static const _auto = '';

  static const _sample = 'Hello! I will read your drills for you. Listen closely, then echo me.';

  @override
  void initState() {
    super.initState();
    // Voices may have been installed since the app started.
    unawaited(appState.voices.refreshDeviceVoices());
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  static String? _idOf(VoiceChoice choice) => switch (choice) {
    AutoVoice() => null,
    DeviceVoiceChoice(:final voice) => voice.id,
    NeuralVoiceChoice() => choice.id,
  };

  Future<void> _togglePreview(String id, VoiceChoice choice) async {
    final again = _previewing == id && _preview.speaking.value;
    await _preview.stop();
    if (again || !mounted) return;
    setState(() => _previewing = id);
    await _preview.play(
      drillId: '',
      tokens: _sample.split(' '),
      speakable: _sample,
      accent: _accent,
      targetWpm: 150,
      voice: choice,
    );
  }

  Future<void> _select(String? id) async {
    await _preview.stop();
    await appState.setVoice(_accent, id == _auto ? null : id);
  }

  Future<void> _download(ModelManager<VoicePack> pack, {required bool resume}) async {
    final spec = pack.spec;
    final size = formatDownloadSize(spec.totalBytes);
    if (!resume && spec.totalBytes > 50000000) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Download ${spec.name}?'),
          content: Text(
            'The voices are $size, downloaded once from ${_sourcesOf(spec)}. Use Wi-Fi if you can: on mobile '
            'data it uses $size of your plan. They run on this device afterwards, offline.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text('Download ($size)')),
          ],
        ),
      );
      if (ok != true) return;
    }
    await pack.download();
    if (pack.installedDir == null) return;
    // The point of downloading voices is to use one: pick it for the accent
    // shown, unless a voice was chosen already.
    final accent = _accent;
    if (appState.settings.value.voiceFor(accent) == null) {
      final first = appState.voices.installedFor(accent).where((v) => v.pack.key == spec.key).firstOrNull;
      if (first != null) await appState.setVoice(accent, first.id);
    }
  }

  Future<void> _confirmRemove(ModelManager<VoicePack> pack) async {
    final installed = pack.status.value.phase == ModelPhase.installed;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(installed ? 'Remove ${pack.spec.name}?' : 'Cancel the download?'),
        content: Text(
          installed
              ? 'Accents that use one of these voices go back to automatic. You can download them again any time '
                    '(${formatDownloadSize(pack.spec.totalBytes)}).'
              : 'The ${formatDownloadSize(pack.status.value.receivedBytes)} downloaded so far will be deleted.',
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
    if (ok != true) return;
    await _preview.stop();
    await appState.removeVoicePack(pack);
  }

  @override
  Widget build(BuildContext context) {
    final voices = appState.voices;
    return Scaffold(
      appBar: AppBar(title: const Text('Reading voice')),
      body: SignalConsumer(
        signals: [
          appState.settings,
          voices.deviceVoices,
          _preview.speaking,
          _preview.preparing,
          for (final p in voices.packs) p.status,
        ],
        builder: (context, _) => PageBody(
          children: [
            Text(
              'The voice that reads drills and paragraphs for you to echo. Each accent keeps its own.',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            SegmentedButton<Accent>(
              segments: [for (final a in Accent.values) ButtonSegment(value: a, label: Text(a.short))],
              selected: {_accent},
              showSelectedIcon: false,
              onSelectionChanged: (v) {
                unawaited(_preview.stop());
                setState(() => _accent = v.first);
              },
            ),
            SectionHeader('${_accent.label} voice', top: 20),
            _voiceList(context),
            const SectionHeader('Free voices to download'),
            if (voices.packs.isEmpty)
              const Card(
                child: ModelTileLayout(
                  icon: Icons.download_outlined,
                  title: 'Natural voices',
                  body: 'Free, natural-sounding US and UK English voices can be downloaded in the Just Echo app on '
                      'your phone or computer. They run on the device, offline.',
                ),
              )
            else ...[
              if (!voices.offersPacksFor(_accent))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InfoBanner(
                    icon: Icons.info_outline_rounded,
                    text: 'There are no downloadable ${_accent.label} voices yet. These read US or UK English.',
                  ),
                ),
              for (final pack in _packsFor(_accent))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: _VoicePackTile(
                      pack: pack,
                      onDownload: (resume) => unawaited(_download(pack, resume: resume)),
                      onRemove: () => unawaited(_confirmRemove(pack)),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Text(
                  'Downloaded over HTTPS from GitHub and Hugging Face; nothing you say or type is sent. The voices '
                  'run on this device, offline. Credits and licences are under Settings > Open-source licences.',
                  style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Packs with voices for [accent] first, in catalog order.
  List<ModelManager<VoicePack>> _packsFor(Accent accent) {
    final packs = appState.voices.packs;
    return [
      ...packs.where((p) => p.spec.accents.contains(accent)),
      ...packs.where((p) => !p.spec.accents.contains(accent)),
    ];
  }

  Widget _voiceList(BuildContext context) {
    final voices = appState.voices;
    final device = ReferenceVoice.ttsSupported ? voices.deviceVoicesFor(_accent) : const <DeviceVoice>[];
    final downloaded = voices.installedFor(_accent);
    final selected = _idOf(appState.voiceFor(_accent)) ?? _auto;

    Widget group(String label) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Text(label, style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant)),
      ),
    );

    return Card(
      child: RadioGroup<String>(
        groupValue: selected,
        onChanged: (id) => unawaited(_select(id)),
        child: Column(
          children: [
            _VoiceTile(
              key: const ValueKey(_auto),
              id: _auto,
              title: 'Automatic',
              subtitle: ReferenceVoice.ttsSupported
                  ? "This device's usual ${_accent.label} voice, or the closest one installed"
                  : 'Linux has no voices of its own: download one below',
              preview: ReferenceVoice.ttsSupported ? () => _togglePreview(_auto, const AutoVoice()) : null,
              state: _previewState(_auto),
            ),
            if (device.isNotEmpty) group('On this device'),
            for (final v in device)
              _VoiceTile(
                key: ValueKey(v.id),
                id: v.id,
                title: v.label,
                subtitle: v.label == v.name ? 'Built into this device' : v.name,
                preview: () => _togglePreview(v.id, DeviceVoiceChoice(v)),
                state: _previewState(v.id),
              ),
            if (downloaded.isNotEmpty) group('Downloaded'),
            for (final c in downloaded)
              _VoiceTile(
                key: ValueKey(c.id),
                id: c.id,
                title: c.voice.name,
                subtitle: '${c.voice.gender.label} · ${c.pack.engine.label}',
                preview: () => _togglePreview(c.id, c),
                state: _previewState(c.id),
              ),
            if (device.isEmpty && downloaded.isEmpty && ReferenceVoice.ttsSupported)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  'No ${_accent.label} voices are listed on this device. Add one in its text-to-speech or speech '
                  'settings${voices.offersPacksFor(_accent) ? ', or download one below' : ''}.',
                  style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  _PreviewState _previewState(String id) {
    if (_previewing != id || !_preview.speaking.value) return _PreviewState.idle;
    return _preview.preparing.value ? _PreviewState.preparing : _PreviewState.playing;
  }
}

enum _PreviewState { idle, preparing, playing }

/// One voice to pick. Key it by [id], so a radio never animates from
/// another voice's state when the device's voices arrive and the list shifts.
class _VoiceTile extends StatelessWidget {
  const _VoiceTile({
    required super.key,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.preview,
    required this.state,
  });

  final String id;
  final String title;
  final String subtitle;
  final VoidCallback? preview;
  final _PreviewState state;

  @override
  Widget build(BuildContext context) => RadioListTile<String>(
    value: id,
    title: Text(title),
    subtitle: Text(subtitle),
    secondary: preview == null
        ? null
        : IconButton(
            tooltip: state == _PreviewState.idle ? 'Hear $title' : 'Stop',
            onPressed: preview,
            icon: switch (state) {
              _PreviewState.idle => const Icon(Icons.play_circle_outline_rounded),
              _PreviewState.preparing => const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              _PreviewState.playing => const Icon(Icons.stop_circle_outlined),
            },
          ),
  );
}

/// Download state and buttons for one voice pack.
class _VoicePackTile extends StatelessWidget {
  const _VoicePackTile({required this.pack, required this.onDownload, required this.onRemove});

  final ModelManager<VoicePack> pack;
  final void Function(bool resume) onDownload;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final spec = pack.spec;
    final status = pack.status.value;
    final size = formatDownloadSize(spec.totalBytes);
    final progressText = '${formatDownloadSize(status.receivedBytes)} of $size';
    final names = [for (final v in spec.voices) v.name].join(', ');
    final about = '${spec.summary}${spec.engine == VoiceEngine.kokoro ? ' Takes a moment to start on older phones.' : ''}';
    final source = 'From ${_sourcesOf(spec)} · ${spec.credit}';

    switch (status.phase) {
      case ModelPhase.installed:
        return ModelTileLayout(
          icon: Icons.record_voice_over_rounded,
          title: spec.name,
          body: '$about Voices: $names.',
          trailing: Icon(Icons.check_circle_rounded, color: context.echo.success),
          footnote: source,
          actions: [TextButton(onPressed: onRemove, child: const Text('Remove'))],
        );
      case ModelPhase.downloading:
        return ModelTileLayout(
          icon: Icons.record_voice_over_outlined,
          title: 'Downloading ${spec.name}',
          body: status.unpacking ? 'Unpacking…' : '$progressText. You can keep practising meanwhile.',
          progress: status.fraction,
          footnote: source,
          actions: [
            OutlinedButton(onPressed: status.unpacking ? null : pack.pause, child: const Text('Pause')),
          ],
        );
      case ModelPhase.paused:
      case ModelPhase.failed:
        final failed = status.phase == ModelPhase.failed;
        return ModelTileLayout(
          icon: Icons.record_voice_over_outlined,
          title: failed ? '${spec.name}: download stopped' : '${spec.name}: download paused',
          body: failed
              ? '${status.error ?? 'The download stopped.'} $progressText downloaded so far.'
              : '$progressText downloaded. Resume to finish; nothing is lost.',
          progress: status.fraction,
          footnote: source,
          actions: [
            TextButton(onPressed: onRemove, child: const Text('Cancel download')),
            FilledButton.tonal(onPressed: () => onDownload(true), child: Text(failed ? 'Try again' : 'Resume')),
          ],
        );
      case ModelPhase.absent:
      case ModelPhase.unsupported:
        return ModelTileLayout(
          icon: Icons.record_voice_over_outlined,
          title: spec.name,
          body: '$about Voices: $names.',
          footnote: source,
          actions: [
            FilledButton.tonal(
              onPressed: status.phase == ModelPhase.unsupported ? null : () => onDownload(false),
              child: Text('Download ($size)'),
            ),
          ],
        );
    }
  }
}

/// Where [pack]'s files come from, e.g. "Hugging Face and GitHub".
String _sourcesOf(VoicePack pack) {
  final hosts = <String>{
    for (final f in pack.files)
      switch (Uri.tryParse(f.urls.first)?.host) {
        'huggingface.co' => 'Hugging Face',
        'github.com' => 'GitHub',
        final other => other ?? 'the internet',
      },
  };
  return hosts.join(' and ');
}
