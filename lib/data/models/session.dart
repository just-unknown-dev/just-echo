import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'analysis.dart';
import 'content.dart';

/// The four ways to practice.
enum PracticeMode {
  pronunciation('Pronunciation Echo', 'Repeat after a clear voice'),
  pacing('Pacing & Rhythm Echo', 'Mimic speeches and conversations'),
  eli5('Explain Like I\'m Five', '60 seconds to make it simple'),
  journal('Voice Journal', 'Speak freely for 2-3 minutes'),
  reading('Read aloud', 'A random paragraph, any time');

  const PracticeMode(this.label, this.tagline);
  final String label;
  final String tagline;

  /// Repeating a reference voice (pronunciation and pacing drills).
  bool get isShadowing => this == pronunciation || this == pacing;

  /// Reading a known script, so words can be checked against it.
  bool get isScripted => isShadowing || this == reading;

  static PracticeMode fromDrillKind(DrillKind kind) => switch (kind) {
    DrillKind.pronunciation => pronunciation,
    DrillKind.pacing => pacing,
    DrillKind.reading => reading,
  };
}

/// One completed recording plus its analysis.
class PracticeSession {
  PracticeSession({
    this.id,
    String? syncId,
    required this.mode,
    required this.createdAt,
    DateTime? updatedAt,
    required this.durationMs,
    required this.title,
    required this.accent,
    this.category,
    this.refId,
    this.audioRef,
    this.promptText,
    this.levels = const [],
    this.levelIntervalMs = 100,
    this.analysis,
  }) : syncId = syncId ?? newSyncId(),
       updatedAt = updatedAt ?? createdAt;

  /// Local database id; null until saved. Differs between devices.
  final int? id;

  /// Stable id shared by every device that has this session (cloud sync).
  final String syncId;

  /// Last change, for last-write-wins sync.
  final DateTime updatedAt;
  final PracticeMode mode;
  final DateTime createdAt;
  final int durationMs;

  /// Drill title, ELI5 topic or journal prompt.
  final String title;
  final Accent accent;
  final String? category;

  /// Content id (drill, topic or prompt) this session practised.
  final String? refId;

  /// Where the audio lives: a file path on native, a blob URL on web.
  final String? audioRef;

  /// Drill script (plain text), topic, or prompt text.
  final String? promptText;

  /// Loudness envelope, 0..1, one value per [levelIntervalMs].
  final List<double> levels;
  final int levelIntervalMs;
  final SpeechAnalysis? analysis;

  Duration get duration => Duration(milliseconds: durationMs);

  PracticeSession copyWith({
    int? id,
    String? audioRef,
    SpeechAnalysis? analysis,
    DateTime? updatedAt,
    bool clearAudio = false,
  }) => PracticeSession(
    id: id ?? this.id,
    syncId: syncId,
    mode: mode,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    durationMs: durationMs,
    title: title,
    accent: accent,
    category: category,
    refId: refId,
    audioRef: clearAudio ? null : (audioRef ?? this.audioRef),
    promptText: promptText,
    levels: levels,
    levelIntervalMs: levelIntervalMs,
    analysis: analysis ?? this.analysis,
  );

  /// Everything except the indexed columns, as JSON text.
  String encodePayload() => jsonEncode({
    'accent': accent.name,
    if (category != null) 'category': category,
    if (promptText != null) 'prompt': promptText,
    'levels': encodeLevels(levels),
    'levelMs': levelIntervalMs,
    if (analysis != null) 'analysis': analysis!.toJson(),
  });

  static PracticeSession fromColumns({
    required int? id,
    String? syncId,
    required String mode,
    required int createdAtMs,
    int? updatedAtMs,
    required int durationMs,
    required String title,
    String? refId,
    String? audioRef,
    required String payload,
  }) {
    final p = (jsonDecode(payload) as Map).cast<String, dynamic>();
    final analysisJson = p['analysis'];
    return PracticeSession(
      id: id,
      syncId: syncId,
      mode: PracticeMode.values.firstWhere(
        (m) => m.name == mode,
        orElse: () => PracticeMode.journal,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMs),
      updatedAt: updatedAtMs == null ? null : DateTime.fromMillisecondsSinceEpoch(updatedAtMs),
      durationMs: durationMs,
      title: title,
      accent: Accent.fromName(p['accent']),
      category: p['category'] as String?,
      refId: refId,
      audioRef: audioRef,
      promptText: p['prompt'] as String?,
      levels: decodeLevels(p['levels'] as String? ?? ''),
      levelIntervalMs: p['levelMs'] as int? ?? 100,
      analysis: analysisJson == null
          ? null
          : SpeechAnalysis.fromJson((analysisJson as Map).cast<String, dynamic>()),
    );
  }

  /// Packs 0..1 levels into one byte each (base64), about 1.3 KB per minute.
  static String encodeLevels(List<double> levels) {
    final bytes = Uint8List(levels.length);
    for (var i = 0; i < levels.length; i++) {
      bytes[i] = (levels[i].clamp(0.0, 1.0) * 255).round();
    }
    return base64Encode(bytes);
  }

  static List<double> decodeLevels(String encoded) {
    if (encoded.isEmpty) return const [];
    return [for (final b in base64Decode(encoded)) b / 255];
  }
}

final Random _rng = Random.secure();

/// A random 20-character id (like Firestore's auto ids): safe in URLs,
/// document paths and SQL literals.
String newSyncId() {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  return String.fromCharCodes(List.generate(20, (_) => chars.codeUnitAt(_rng.nextInt(chars.length))));
}

/// True for ids that [newSyncId] (or Firestore) could produce.
bool isValidSyncId(String id) => RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(id);
