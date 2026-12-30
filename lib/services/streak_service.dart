class StreakService {
  static const int _msPerDay = Duration.millisecondsPerDay;

  /// Formats a calendar date as `YYYY-MM-DD` without allocating a `DateFormat`.
  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Converts a `YYYY-MM-DD` string into a DST-free integer epoch day.
  static int? parseDayNumber(String dateKey) {
    if (dateKey.length == 10 &&
        dateKey.codeUnitAt(4) == 0x2D &&
        dateKey.codeUnitAt(7) == 0x2D) {
      final year = int.tryParse(dateKey.substring(0, 4));
      final month = int.tryParse(dateKey.substring(5, 7));
      final day = int.tryParse(dateKey.substring(8, 10));
      if (year != null && month != null && day != null) {
        return DateTime.utc(year, month, day).millisecondsSinceEpoch ~/
            _msPerDay;
      }
    }

    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null) return null;
    return DateTime.utc(parsed.year, parsed.month, parsed.day)
            .millisecondsSinceEpoch ~/
        _msPerDay;
  }

  static int calculateStreak({
    required Set<String> completedDays,
    required DateTime today,
  }) {
    if (completedDays.isEmpty) return 0;

    // Step through UTC calendar dates to avoid DST transition shifts.
    var currentDay = DateTime.utc(today.year, today.month, today.day);

    // If today is not completed, start counting from yesterday.
    if (!completedDays.contains(formatDate(currentDay))) {
      currentDay = currentDay.subtract(const Duration(days: 1));
    }

    int streak = 0;

    while (completedDays.contains(formatDate(currentDay))) {
      streak++;
      currentDay = currentDay.subtract(const Duration(days: 1));
    }

    return streak;
  }

  static int calculateBestStreak(Set<String> completedDays) {
    if (completedDays.isEmpty) return 0;
    if (completedDays.length == 1) {
      return parseDayNumber(completedDays.first) != null ? 1 : 0;
    }

    final dayNumbers = <int>[];
    for (final dateKey in completedDays) {
      final dayNumber = parseDayNumber(dateKey);
      if (dayNumber != null) {
        dayNumbers.add(dayNumber);
      }
    }

    if (dayNumbers.isEmpty) return 0;

    dayNumbers.sort();

    int best = 1;
    int current = 1;

    for (int i = 1; i < dayNumbers.length; i++) {
      final difference = dayNumbers[i] - dayNumbers[i - 1];
      if (difference == 1) {
        current++;
        if (current > best) best = current;
      } else if (difference > 1) {
        current = 1;
      }
    }

    return best;
  }

  static Set<String> getCompletedDays(
    Map<String, int> completionHistory,
    int dailyTarget,
  ) {
    if (completionHistory.isEmpty) return const <String>{};

    final completed = <String>{};
    for (final entry in completionHistory.entries) {
      if (entry.value >= dailyTarget) {
        completed.add(entry.key);
      }
    }
    return completed;
  }
}
