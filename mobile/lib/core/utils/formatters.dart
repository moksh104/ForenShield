/// Shared human-readable formatting helpers for dates, activities, difficulties,
/// durations, and status labels across ForenShield.
class AppFormatters {
  AppFormatters._();

  /// Converts an ISO-8601 / SQL timestamp into relative time (e.g. "2 months ago").
  /// Returns trimmed input if already human-formatted (e.g. "2h ago") or '' if empty.
  static String relativeTime(String raw, {DateTime? now}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';

    final normalizedIso = trimmed.contains(' ') && !trimmed.contains('T')
        ? trimmed.replaceFirst(' ', 'T')
        : trimmed;
    final parsed = DateTime.tryParse(normalizedIso);
    if (parsed == null) {
      return trimmed;
    }

    final current = (now ?? DateTime.now()).toUtc();
    final diff = current.difference(parsed.toUtc());
    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return '$m ${m == 1 ? 'minute' : 'minutes'} ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return '$h ${h == 1 ? 'hour' : 'hours'} ago';
    }
    if (diff.inDays < 30) {
      final d = diff.inDays;
      return '$d ${d == 1 ? 'day' : 'days'} ago';
    }
    if (diff.inDays < 365) {
      final mo = (diff.inDays / 30).floor().clamp(1, 11);
      return '$mo ${mo == 1 ? 'month' : 'months'} ago';
    }
    final yr = (diff.inDays / 365).floor();
    return '$yr ${yr == 1 ? 'year' : 'years'} ago';
  }

  /// Maps raw action/type tokens and titles to clean human-readable labels.
  static String activityTitle({
    required String type,
    required String rawTitle,
    String subtitle = '',
    int xp = 0,
  }) {
    final cleanedTitle = rawTitle.trim();
    final lowerType = type.trim().toLowerCase();
    final lowerTitle = cleanedTitle.toLowerCase();

    String base;
    if (lowerTitle.isEmpty ||
        lowerTitle == 'xp_gain' ||
        lowerTitle == 'xp earned') {
      if (lowerType.contains('investigation') ||
          lowerType.contains('verdict') ||
          subtitle.toLowerCase().contains('investigation')) {
        base = 'Investigation Lab';
      } else if (lowerType.contains('lesson') ||
          lowerType.contains('course') ||
          lowerType.contains('quiz') ||
          subtitle.toLowerCase().contains('academy')) {
        base = 'Cyber Academy';
      } else if (lowerType.contains('sim') ||
          subtitle.toLowerCase().contains('simulation')) {
        base = 'Simulation Lab';
      } else if (lowerType.contains('achievement') ||
          lowerType.contains('badge')) {
        base = 'Achievement Unlocked';
      } else {
        base = subtitle.trim().isNotEmpty ? subtitle.trim() : 'Security Activity';
      }
    } else if (lowerTitle.startsWith('solved investigation case:')) {
      base = subtitle.trim().isNotEmpty
          ? subtitle.trim()
          : 'Investigation Lab';
    } else if (lowerTitle == 'achievement_reward') {
      base = 'Achievement Bonus';
    } else {
      base = cleanedTitle.replaceAll('_', ' ');
    }

    if (xp > 0) {
      return '$base +$xp XP';
    }
    return base;
  }

  /// Combines humanised activity title and relative time cleanly.
  static String activitySummary({
    required String type,
    required String title,
    String subtitle = '',
    int xp = 0,
    String timestamp = '',
  }) {
    final label = activityTitle(
      type: type,
      rawTitle: title,
      subtitle: subtitle,
      xp: xp,
    );
    final rel = relativeTime(timestamp);
    return rel.isNotEmpty ? '$label · $rel' : label;
  }

  /// Standardises difficulty text (Beginner / Intermediate / Advanced).
  static String difficultyLabel(String raw) {
    final v = raw.trim().toLowerCase();
    if (v == 'beginner' || v == 'easy') return 'Beginner';
    if (v == 'intermediate' || v == 'medium') return 'Intermediate';
    if (v == 'advanced' || v == 'hard') return 'Advanced';
    if (v.isEmpty) return 'Intermediate';
    return '${v[0].toUpperCase()}${v.substring(1)}';
  }

  /// Capitalises and normalises status labels (e.g. "IN_PROGRESS" -> "In Progress").
  static String statusLabel(String raw) {
    final cleaned = raw.trim().replaceAll('_', ' ');
    if (cleaned.isEmpty) return 'Pending';
    return cleaned
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  /// Formats minutes into "Xh Ym" or "Ym".
  static String durationLabel(int minutes) {
    if (minutes <= 0) return '0m';
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }
}
