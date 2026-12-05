import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;

import '../../../data/models/content.dart';
import '../../analysis/asr/speech_model_manager.dart';
import 'neural_tts.dart';
import 'voice_catalog.dart';

/// A text-to-speech voice that came with the device.
class DeviceVoice {
  const DeviceVoice({required this.name, required this.locale, this.identifier});

  /// As the engine names it; flutter_tts selects voices by name and locale.
  final String name;

  /// As the engine reports it, e.g. `en-US`.
  final String locale;

  /// Apple platforms pick voices by this.
  final String? identifier;

  String get id => '${VoiceLibrary.devicePrefix}$name';

  bool speaks(Accent accent) => locale.replaceAll('_', '-').toLowerCase() == accent.locale.toLowerCase();

  /// Android names its voices like `en-us-x-iol-local`; those read better as
  /// "Voice IOL".
  String get label {
    final lower = name.toLowerCase();
    final android = RegExp(r'^[a-z]{2,3}-[a-z]{2}-x-([a-z0-9]+)-(local|network)$').firstMatch(lower);
    if (android != null) return 'Voice ${android.group(1)!.toUpperCase()}';
    if (RegExp(r'^[a-z]{2,3}-[a-z]{2}-language$').hasMatch(lower)) return 'Standard voice';
    return name;
  }

  /// The voices in flutter_tts's `getVoices` reply that read on the device,
  /// sorted by [label]. Leaves out voices that send the text online or aren't
  /// downloaded yet (Android), and Apple's novelty voices.
  static List<DeviceVoice> listFrom(Object? reply) {
    if (reply is! List) return const [];
    final seen = <String>{};
    final voices = <DeviceVoice>[];
    for (final v in reply) {
      if (v is! Map) continue;
      final name = v['name']?.toString() ?? '';
      final locale = v['locale']?.toString() ?? '';
      if (name.isEmpty || locale.isEmpty) continue;
      if (v['network_required']?.toString() == '1') continue;
      if (v['features']?.toString().contains('notInstalled') ?? false) continue;
      final identifier = v['identifier']?.toString();
      if (identifier != null && identifier.contains('.speech.synthesis.voice.')) continue;
      if (seen.add('$name|$locale')) voices.add(DeviceVoice(name: name, locale: locale, identifier: identifier));
    }
    voices.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return voices;
  }
}

/// How the reference reading sounds for one accent.
sealed class VoiceChoice {
  const VoiceChoice();

  /// Shown to people.
  String get label;
}

/// The device's own voice for the accent, or the closest one installed.
final class AutoVoice extends VoiceChoice {
  const AutoVoice();

  @override
  String get label => 'Automatic (device voice)';
}

final class DeviceVoiceChoice extends VoiceChoice {
  const DeviceVoiceChoice(this.voice);
  final DeviceVoice voice;

  @override
  String get label => voice.label;
}

/// A downloaded voice, run on the device.
final class NeuralVoiceChoice extends VoiceChoice {
  const NeuralVoiceChoice({required this.pack, required this.voice, required this.model, required this.tts});

  final VoicePack pack;
  final PackVoice voice;
  final NeuralModel model;
  final NeuralTts tts;

  String get id => VoiceLibrary.neuralId(pack, voice);

  @override
  String get label => voice.name;

  /// [text] at about [wordsPerMinute].
  Future<NeuralAudio> speak(String text, {required int wordsPerMinute}) => tts.speak(
    model,
    text,
    speakerId: voice.speakerId,
    speed: (wordsPerMinute / pack.wordsPerMinute).clamp(0.7, 1.4),
  );
}

/// The voices the reference reading can use: the device's own, and free
/// voice packs downloaded on request ([VoiceCatalog]).
///
/// A choice is saved per accent as an id: `device/<name>` or
/// `<pack key>/<voice key>`. One that is no longer available (voice
/// uninstalled, pack removed) reads as automatic.
class VoiceLibrary {
  VoiceLibrary({required this.packs, required this.tts, required this.readDeviceVoices});

  static const devicePrefix = 'device/';
  static String neuralId(VoicePack pack, PackVoice voice) => '${pack.key}/${voice.key}';

  /// Download state of each pack, in catalog order. Empty where downloaded
  /// voices can't run (the web).
  final List<ModelManager<VoicePack>> packs;

  /// Runs downloaded voices; null where they can't run.
  final NeuralTts? tts;

  /// Lists the device's text-to-speech voices.
  final Future<List<DeviceVoice>> Function() readDeviceVoices;

  /// The device's voices, once [refreshDeviceVoices] has read them.
  final deviceVoices = Signal<List<DeviceVoice>>(const []);
  bool _deviceVoicesRead = false;

  Future<void> refreshDeviceVoices() async {
    try {
      final voices = await readDeviceVoices();
      deviceVoices.value = voices;
      // Browsers list their voices late: an empty list proves nothing.
      _deviceVoicesRead = voices.isNotEmpty;
    } catch (e) {
      debugPrint('Could not list device voices: $e');
    }
  }

  /// Re-reads which packs are on the device. Call once at start-up.
  Future<void> refresh() => Future.wait([for (final m in packs) m.refresh()]);

  List<DeviceVoice> deviceVoicesFor(Accent accent) => [
    for (final v in deviceVoices.value)
      if (v.speaks(accent)) v,
  ];

  /// Downloaded voices for [accent], best pack first.
  List<NeuralVoiceChoice> installedFor(Accent accent) => [
    for (final m in packs)
      if (m.installedDir != null)
        for (final v in m.spec.voicesFor(accent)) ?_neural(m, v),
  ];

  /// Whether some pack offers voices for [accent].
  bool offersPacksFor(Accent accent) => packs.any((m) => m.spec.accents.contains(accent));

  /// The voice saved as [id] for [accent].
  VoiceChoice resolve(Accent accent, String? id) {
    if (id == null) return const AutoVoice();
    if (id.startsWith(devicePrefix)) {
      final name = id.substring(devicePrefix.length);
      final found = deviceVoices.value.where((v) => v.name == name).firstOrNull;
      if (found != null) return DeviceVoiceChoice(found);
      // Not listed yet: trust the saved name until the list says otherwise.
      return _deviceVoicesRead ? const AutoVoice() : DeviceVoiceChoice(DeviceVoice(name: name, locale: accent.locale));
    }
    final slash = id.indexOf('/');
    if (slash < 0) return const AutoVoice();
    final packKey = id.substring(0, slash);
    final voiceKey = id.substring(slash + 1);
    for (final m in packs) {
      if (m.spec.key != packKey) continue;
      final voice = m.spec.voice(voiceKey);
      return (voice == null ? null : _neural(m, voice)) ?? const AutoVoice();
    }
    return const AutoVoice();
  }

  NeuralVoiceChoice? _neural(ModelManager<VoicePack> m, PackVoice voice) {
    final dir = m.installedDir;
    final engine = tts;
    if (dir == null || engine == null) return null;
    return NeuralVoiceChoice(pack: m.spec, voice: voice, model: NeuralModel.of(m.spec, dir, voice), tts: engine);
  }

  /// Frees the loaded voice model, e.g. when a phone app goes to the
  /// background.
  Future<void> release() async => tts?.close();
}
