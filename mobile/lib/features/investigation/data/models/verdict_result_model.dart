/// Result returned by the server after a verdict submission.
class VerdictResult {
  final String verdictStatus;
  final int score;
  final bool isCorrect;
  final String explanationText;
  final int xpEarned;
  final int bonusXp;
  final bool wasDuplicate;
  final List<String> newAchievements;

  const VerdictResult({
    this.verdictStatus = '',
    required this.score,
    required this.isCorrect,
    this.explanationText = '',
    required this.xpEarned,
    required this.bonusXp,
    required this.wasDuplicate,
    required this.newAchievements,
  });

  factory VerdictResult.fromJson(Map<String, dynamic> json) {
    final correct = json['is_correct'] as bool? ?? false;
    return VerdictResult(
      verdictStatus: json['verdict_status'] as String? ??
          (correct ? 'CORRECT' : 'INCORRECT'),
      score: (json['score'] as num?)?.toInt() ?? 0,
      isCorrect: correct,
      explanationText: json['explanation_text'] as String? ?? '',
      xpEarned: (json['xp_earned'] as num?)?.toInt() ?? 0,
      bonusXp: (json['bonus_xp'] as num?)?.toInt() ?? 0,
      wasDuplicate: json['was_duplicate'] as bool? ?? false,
      newAchievements:
          (json['new_achievements'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
