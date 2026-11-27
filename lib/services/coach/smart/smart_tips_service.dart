import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_signals/just_signals.dart' hide AsyncSnapshot;
import 'package:path_provider/path_provider.dart';

import '../../../data/models/analysis.dart';
import '../../../data/models/session.dart';
import '../../analysis/asr/speech_model_manager.dart';
import '../../analysis/text_utils.dart';
import 'coach_model.dart';
import 'device_check.dart';
import 'device_specs.dart';
import 'smart_tips_prompt.dart';
import 'text_generator.dart';

enum SmartTipsPhase { queued, running, failed }

/// Where one take's smart tips are up to.
class SmartTipsJob {
  const SmartTipsJob(this.phase, {this.error});
  final SmartTipsPhase phase;

  /// Why it failed, in plain words.
  final String? error;
}

/// Tips the model wrote for one take.
class SmartTipsResult {
  const SmartTipsResult(this.tips, this.model);
  final List<CoachTip> tips;

  /// The model's name, shown with the tips.
  final String model;
}

/// Writes smart tips: owns the optional language model (its download and
/// device check) and runs one take at a time through it, after analysis,
/// so results never wait for it.
class SmartTipsService {
  SmartTipsService({
    required this.model,
    required TextGenerator Function(String modelPath) generator,
    Future<DeviceSpecs> Function()? readSpecs,
    this.idleUnload = const Duration(minutes: 2),
    this.timeLimit = const Duration(minutes: 5),
  }) : _newGenerator = generator,
       _readSpecs = readSpecs ?? _defaultSpecs;

  final ModelManager<CoachModelSpec> model;
  final TextGenerator Function(String modelPath) _newGenerator;
  final Future<DeviceSpecs> Function() _readSpecs;

  /// How long the model stays in memory after the last take.
  final Duration idleUnload;

  /// A take that takes longer than this is given up on.
  final Duration timeLimit;

  /// Takes waiting for, or being given, smart tips, by session id.
  final jobs = Signal<Map<int, SmartTipsJob>>(const {});

  /// The last device check; null until [checkDevice] has run.
  final readiness = Signal<DeviceReadiness?>(null);

  /// Set when the model downloaded but couldn't start on this device.
  final loadError = Signal<String?>(null);

  bool get installed => model.installedDir != null;

  static Future<DeviceSpecs> _defaultSpecs() async =>
      readDeviceSpecs((await getApplicationSupportDirectory()).path);

  /// Checks memory, processor and free storage against what the model
  /// needs, for the part of the download still to come.
  Future<DeviceReadiness> checkDevice() async {
    final specs = await _readSpecs();
    final remaining = model.spec.totalBytes - model.status.value.receivedBytes;
    final r = DeviceCheck.evaluate(specs, remainingBytes: installed ? 0 : remaining);
    readiness.value = r;
    return r;
  }

  final _queue = <_Job>[];
  _Job? _running;
  bool _paused = false;
  TextGenerator? _generator;
  String? _generatorPath;
  Timer? _idleTimer;

  /// Queues [s] (which must pass [SmartTipsPrompt.unavailableReason]) and
  /// completes with its tips, or null if it was dropped or failed; [jobs]
  /// says which.
  Future<SmartTipsResult?> write(PracticeSession s) {
    final id = s.id!;
    final existing = _running?.session.id == id ? _running : _queue.where((j) => j.session.id == id).firstOrNull;
    if (existing != null) return existing.done.future;
    final job = _Job(s);
    _queue.add(job);
    _setJob(id, const SmartTipsJob(SmartTipsPhase.queued));
    unawaited(_pump());
    return job.done.future;
  }

  /// Forgets [sessionId] (it was deleted): dequeues or stops it.
  void drop(int sessionId) {
    final i = _queue.indexWhere((j) => j.session.id == sessionId);
    if (i >= 0) _queue.removeAt(i).done.complete(null);
    if (_running?.session.id == sessionId) {
      _running!.dropped = true;
      _generator?.cancel();
    }
    _clearJob(sessionId);
  }

  /// Stops everything (all practice was deleted).
  void dropAll() {
    for (final j in [..._queue]) {
      drop(j.session.id!);
    }
    if (_running != null) drop(_running!.session.id!);
  }

  /// The app went to the background: stop the model, keeping the queue.
  /// Phones don't let apps use the GPU in the background, and a loaded model
  /// makes the app the first one the system closes.
  Future<void> pause() async {
    if (_paused) return;
    _paused = true;
    _generator?.cancel();
    _idleTimer?.cancel();
    await _generator?.unload();
  }

  /// Back in the foreground: carry on with the queue.
  void resume() {
    if (!_paused) return;
    _paused = false;
    unawaited(_pump());
  }

  /// Deletes the model (stopping any work first, since a loaded model file
  /// can't be deleted on Windows).
  Future<void> removeModel() async {
    dropAll();
    await _releaseGenerator();
    loadError.value = null;
    await model.remove();
    if (readiness.value != null) unawaited(checkDevice());
  }

  /// Frees the model before the app quits.
  Future<void> dispose() async {
    dropAll();
    await _releaseGenerator();
  }

  Future<void> _releaseGenerator() async {
    _idleTimer?.cancel();
    final g = _generator;
    _generator = null;
    _generatorPath = null;
    g?.cancel();
    await g?.unload();
  }

  Future<void> _pump() async {
    if (_running != null || _paused) return;
    while (_queue.isNotEmpty && !_paused) {
      _idleTimer?.cancel();
      final job = _running = _queue.removeAt(0);
      final id = job.session.id!;
      _setJob(id, const SmartTipsJob(SmartTipsPhase.running));
      try {
        final tips = await _run(job.session);
        _clearJob(id);
        job.done.complete(job.dropped ? null : SmartTipsResult(tips, model.spec.name));
      } on GenerationCancelled {
        if (_paused && !job.dropped) {
          // Picked up again on resume.
          _queue.insert(0, job);
          _setJob(id, const SmartTipsJob(SmartTipsPhase.queued));
        } else {
          _clearJob(id);
          job.done.complete(null);
        }
      } on ModelLoadFailed catch (e) {
        debugPrint('Smart tips model failed to load: ${e.message}');
        loadError.value = e.message;
        await _releaseGenerator();
        _fail(job, "The AI model couldn't start on this device.");
      } on TimeoutException {
        _fail(job, 'This took too long on this device.');
      } catch (e, st) {
        debugPrint('Smart tips failed: $e\n$st');
        _fail(job, "The AI model couldn't write tips for this take.");
      } finally {
        _running = null;
      }
    }
    if (_queue.isEmpty && _generator != null) {
      _idleTimer = Timer(idleUnload, () => unawaited(_releaseGenerator()));
    }
  }

  Future<List<CoachTip>> _run(PracticeSession s) async {
    final dir = model.installedDir;
    if (dir == null) throw const ModelLoadFailed('The model is not installed.');
    final path = '$dir/${model.spec.file.name}';
    if (_generatorPath != path) {
      await _releaseGenerator();
      _generator = _newGenerator(path);
      _generatorPath = path;
    }
    final generator = _generator!;
    final watch = Stopwatch()..start();
    final seed = stableHash(s.syncId);
    var tips = await _attempt(generator, s, seed);
    // Small models sometimes misquote; the improvement is worth one retry.
    if (!SmartTipsPrompt.hasImprovement(tips)) {
      final again = await _attempt(generator, s, seed + 1);
      if (SmartTipsPrompt.hasImprovement(again) || again.length > tips.length) tips = again;
    }
    debugPrint('Smart tips: ${tips.length} for session ${s.id} in ${watch.elapsedMilliseconds} ms');
    return tips;
  }

  Future<List<CoachTip>> _attempt(TextGenerator generator, PracticeSession s, int seed) async {
    final reply = generator.generateJson(
      system: SmartTipsPrompt.system,
      user: SmartTipsPrompt.user(s),
      schema: SmartTipsPrompt.schema(s.mode),
      maxTokens: SmartTipsPrompt.maxTokens,
      seed: seed,
    );
    final Map<String, dynamic> json;
    try {
      json = await reply.timeout(timeLimit);
    } on TimeoutException {
      // Let the model stop before the next take starts.
      generator.cancel();
      try {
        await reply;
      } catch (_) {}
      rethrow;
    }
    loadError.value = null;
    return SmartTipsPrompt.parse(json, s.analysis!);
  }

  void _fail(_Job job, String message) {
    final id = job.session.id!;
    if (job.dropped) {
      _clearJob(id);
    } else {
      _setJob(id, SmartTipsJob(SmartTipsPhase.failed, error: message));
    }
    job.done.complete(null);
  }

  void _setJob(int id, SmartTipsJob job) => jobs.value = {...jobs.value, id: job};

  void _clearJob(int id) {
    if (!jobs.value.containsKey(id)) return;
    jobs.value = {...jobs.value}..remove(id);
  }
}

class _Job {
  _Job(this.session);
  final PracticeSession session;
  final done = Completer<SmartTipsResult?>();

  /// The session was deleted while the model worked on it.
  bool dropped = false;
}
