import 'package:flutter_test/flutter_test.dart';
import 'package:forenshield/core/utils/formatters.dart';

void main() {
  group('AppFormatters Tests', () {
    test('relativeTime formats ISO timestamps accurately', () {
      final now = DateTime.utc(2026, 12, 14, 12, 0, 0);
      expect(
        AppFormatters.relativeTime('2026-10-10T12:00:00Z', now: now),
        '2 months ago',
      );
      expect(
        AppFormatters.relativeTime('2026-12-14T10:00:00Z', now: now),
        '2 hours ago',
      );
      expect(
        AppFormatters.relativeTime('2026-12-14T11:59:45Z', now: now),
        'Just now',
      );
    });

    test('activitySummary humanizes xp_gain and preserves clean titles', () {
      final now = DateTime.utc(2026, 12, 14, 12, 0, 0);
      expect(
        AppFormatters.activitySummary(
          type: 'investigation_completed',
          title: 'xp_gain',
          subtitle: 'Investigation Lab',
          xp: 400,
          timestamp: '2026-10-10T12:00:00Z',
        ).contains('xp_gain'),
        isFalse,
      );
      expect(
        AppFormatters.activityTitle(
          type: 'investigation_completed',
          rawTitle: 'xp_gain',
          subtitle: 'Investigation Lab',
          xp: 400,
        ),
        'Investigation Lab +400 XP',
      );
      expect(
        AppFormatters.difficultyLabel('medium'),
        'Intermediate',
      );
      expect(
        AppFormatters.statusLabel('IN_PROGRESS'),
        'In Progress',
      );
      expect(
        AppFormatters.durationLabel(125),
        '2h 5m',
      );
      expect(now.year, 2026);
    });
  });
}
