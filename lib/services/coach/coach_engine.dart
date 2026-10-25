import '../../data/models/analysis.dart';
import '../../data/models/content.dart';
import '../../data/models/session.dart';

class CoachInput {
  const CoachInput({
    required this.mode,
    required this.analysis,
    required this.accent,
    required this.seed,
    this.drill,
    this.topicTitle,
    this.hasSpeech = true,
  });

  final PracticeMode mode;

  /// Analysis without tips yet.
  final SpeechAnalysis analysis;
  final Accent accent;
  final int seed;
  final Drill? drill;
  final String? topicTitle;
  final bool hasSpeech;
}

class CoachResult {
  const CoachResult({required this.tips, required this.headline});
  final List<CoachTip> tips;
  final String headline;
}

/// Writes coaching feedback from an analysis.
///
/// v1 uses [RuleBasedCoach]. An optional on-device language model can
/// implement this interface later for more personal tips.
abstract class CoachEngine {
  String get name;
  Future<CoachResult> coach(CoachInput input);
}
