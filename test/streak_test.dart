import 'package:flutter_test/flutter_test.dart';
import 'package:habbit_tracker/services/streak_service.dart';

void main() {
  group('Habit Streak Tests', () {
    test('1. Never done', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {},
          today: DateTime(2026, 12, 7),
        ),
        0,
      );
    });

    test('2. Just started today', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {'2026-12-07'},
          today: DateTime(2026, 12, 7),
        ),
        1,
      );
    });

    test('3. Three consecutive days', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2026-12-05',
            '2026-12-06',
            '2026-12-07',
          },
          today: DateTime(2026, 12, 7),
        ),
        3,
      );
    });

    test('4. Today not done yet', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2026-12-05',
            '2026-12-06',
          },
          today: DateTime(2026, 12, 7),
        ),
        2,
      );
    });

    test('5. Yesterday was missed', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2026-12-04',
            '2026-12-05',
          },
          today: DateTime(2026, 12, 7),
        ),
        0,
      );
    });

    test('6. Gap resets streak', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2026-12-01',
            '2026-12-02',
            '2026-12-03',
            '2026-12-05',
            '2026-12-06',
            '2026-12-07',
          },
          today: DateTime(2026, 12, 7),
        ),
        3,
      );
    });

    test('7. Month end transition', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2026-11-29',
            '2026-11-30',
            '2026-12-01',
          },
          today: DateTime(2026, 12, 1),
        ),
        3,
      );
    });

    test('8. Year end transition', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2025-12-30',
            '2025-12-31',
            '2026-01-01',
          },
          today: DateTime(2026, 1, 1),
        ),
        3,
      );
    });

    test('9. Leap year transition', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2028-02-28',
            '2028-02-29',
            '2028-03-01',
          },
          today: DateTime(2028, 3, 1),
        ),
        3,
      );
    });

    test('10. Daily target not reached', () {
      final history = {
        '2026-12-07': 3,
      };

      final completedDays = StreakService.getCompletedDays(
        history,
        8,
      );

      expect(
        StreakService.calculateStreak(
          completedDays: completedDays,
          today: DateTime(2026, 12, 7),
        ),
        0,
      );
    });

    test('11. Local date boundaries', () {
      expect(
        StreakService.calculateStreak(
          completedDays: {
            '2026-12-06',
            '2026-12-07',
          },
          today: DateTime(2026, 12, 7),
        ),
        2,
      );
    });

    test('12. Deleting previous completion recalculates streak', () {
      final completedDays = {
        '2026-12-06',
        '2026-12-07',
      };

      expect(
        StreakService.calculateStreak(
          completedDays: completedDays,
          today: DateTime(2026, 12, 7),
        ),
        2,
      );

      completedDays.remove('2026-12-06');

      expect(
        StreakService.calculateStreak(
          completedDays: completedDays,
          today: DateTime(2026, 12, 7),
        ),
        1,
      );
    });

    test('13. Best streak computes longest run across gaps and years', () {
      expect(
        StreakService.calculateBestStreak({
          '2025-12-30',
          '2025-12-31',
          '2026-01-01',
          '2026-01-02',
          '2026-01-05',
          '2026-01-06',
        }),
        4,
      );
      expect(StreakService.calculateBestStreak({}), 0);
      expect(StreakService.calculateBestStreak({'2026-12-07'}), 1);
    });

    test('14. formatDate and parseDayNumber handle leap years cleanly', () {
      expect(StreakService.formatDate(DateTime(2028, 2, 29)), '2028-02-29');
      final feb29 = StreakService.parseDayNumber('2028-02-29');
      final mar01 = StreakService.parseDayNumber('2028-03-01');
      expect(feb29, isNotNull);
      expect(mar01, isNotNull);
      expect(mar01! - feb29!, 1);
    });
  });
}