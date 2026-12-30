import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../services/app_preferences.dart';
import '../services/notification_service.dart';
import '../services/streak_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../widgets/liquid_glass.dart';
import 'add_habbit_screen.dart';
import 'settings_screen.dart';

final DateFormat _weekdayFormat = DateFormat('E');
final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');

class HomeScreen extends StatefulWidget {
  final AppPreferences? preferences;

  const HomeScreen({super.key, this.preferences});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const List<GlassNavItem> _navItems = [
    GlassNavItem(
      label: 'Habits',
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
    ),
    GlassNavItem(
      label: 'Insights',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
    ),
    GlassNavItem(
      label: 'Settings',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
    ),
  ];

  int _selectedTab = 0;
  final List<bool> _visitedTabs = [true, false, false];
  List<Habit> _habits = const [];
  final Map<int, Map<String, int>> _history = {};
  _DashboardStats _stats = _DashboardStats.empty(DateTime.now());
  bool _isLoading = true;
  Future<void> _dbWriteChain = Future<void>.value();

  AppPreferences get _preferences =>
      widget.preferences ?? AppPreferences.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadHabits(syncReminders: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _isLoading) return;

    final now = DateTime.now();
    if (StreakService.formatDate(now) != _stats.todayKey) {
      setState(() {
        _stats = _DashboardStats.compute(
          habits: _habits,
          history: _history,
          now: now,
        );
      });
    }
  }

  Future<T> _enqueueDbWrite<T>(Future<T> Function() action) {
    final completer = Completer<T>();

    _dbWriteChain = _dbWriteChain.then((_) async {
      try {
        final result = await action();
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      } catch (e, stackTrace) {
        if (!completer.isCompleted) {
          completer.completeError(e, stackTrace);
        }
      }
    });

    return completer.future;
  }

  Future<void> _loadHabits({required bool syncReminders}) async {
    try {
      // Wait for any in-flight local mutations so reads never return stale data.
      await _dbWriteChain;

      final results = await Future.wait<Object>([
        DatabaseHelper.instance.getHabits(),
        DatabaseHelper.instance.getAllCompletionHistories(),
      ]);

      if (!mounted) return;

      final habits = results[0] as List<Habit>;
      final histories = results[1] as Map<int, Map<String, int>>;
      final now = DateTime.now();

      _history
        ..clear()
        ..addAll(histories);

      final stats = _DashboardStats.compute(
        habits: habits,
        history: _history,
        now: now,
      );

      setState(() {
        _habits = habits;
        _stats = stats;
        _isLoading = false;
      });

      // Reconcile OS reminders after the dashboard is painted without
      // delaying UI rendering. Unchanged reminders are skipped automatically.
      if (syncReminders) {
        unawaited(
          NotificationService.instance
              .syncReminders(habits)
              .catchError((Object e) {
            debugPrint('Reminder sync error: $e');
          }),
        );
      }
    } catch (e) {
      debugPrint('Error loading habits: $e');

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openAddHabit() async {
    final result = await Navigator.push<bool>(
      context,
      GlassPageRoute<bool>(
        builder: (context) => const AddHabitScreen(),
      ),
    );

    if (result == true && mounted) {
      await _loadHabits(syncReminders: false);
    }
  }

  Future<void> _editHabit(Habit habit) async {
    final result = await Navigator.push<bool>(
      context,
      GlassPageRoute<bool>(
        builder: (context) => AddHabitScreen(habit: habit),
      ),
    );

    if (result == true && mounted) {
      await _loadHabits(syncReminders: false);
    }
  }

  Future<void> _deleteHabit(Habit habit) async {
    final habitId = habit.id;
    if (habitId == null) return;

    final dangerColor = context.palette.danger;
    final secondaryColor = context.palette.textSecondary;

    final confirm = await showGlassDialog<bool>(
      context: context,
      title: 'Delete habit?',
      message: 'Are you sure you want to delete "${habit.name}"? '
          'Its completion history will also be deleted.',
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          style: TextButton.styleFrom(foregroundColor: secondaryColor),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        GlassPressScale(
          child: FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: dangerColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ),
      ],
    );

    if (confirm != true || !mounted) return;

    try {
      await _enqueueDbWrite(() => DatabaseHelper.instance.deleteHabit(habitId));
    } catch (e) {
      debugPrint('Error deleting habit: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete the habit. Please try again.'),
          ),
        );
      }
      return;
    }

    if (!mounted) return;

    final updatedHabits =
        _habits.where((item) => item.id != habitId).toList(growable: false);
    _history.remove(habitId);

    setState(() {
      _habits = updatedHabits;
      _stats = _DashboardStats.compute(
        habits: updatedHabits,
        history: _history,
        now: DateTime.now(),
      );
    });

    unawaited(
      NotificationService.instance
          .cancelReminder(habitId)
          .catchError((Object e) {
        debugPrint('Reminder cancel error for ${habit.name}: $e');
      }),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${habit.name} deleted')),
    );
  }

  void _completeHabit(Habit habit) {
    final habitId = habit.id;
    if (habitId == null) return;

    final now = DateTime.now();
    final todayKey = StreakService.formatDate(now);
    final habitHistory = _history.putIfAbsent(habitId, () => <String, int>{});
    final currentCount = habitHistory[todayKey] ?? 0;

    if (currentCount >= habit.dailyTarget) return;

    // Update UI state synchronously so taps feel instantaneous and rapid
    // double-taps cannot overshoot dailyTarget.
    HapticFeedback.lightImpact();
    habitHistory[todayKey] = currentCount + 1;
    setState(() {
      _stats = _DashboardStats.compute(
        habits: _habits,
        history: _history,
        now: now,
      );
    });

    unawaited(
      _enqueueDbWrite(
        () => DatabaseHelper.instance.incrementCompletion(habitId, todayKey),
      ).catchError((Object e) {
        debugPrint('Error updating completion for ${habit.name}: $e');
        if (mounted) {
          unawaited(_loadHabits(syncReminders: false));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save completion. Please try again.'),
            ),
          );
        }
        return currentCount;
      }),
    );
  }

  void _selectTab(int index) {
    if (_selectedTab == index) return;
    setState(() {
      _selectedTab = index;
      _visitedTabs[index] = true;
    });
  }

  Widget _buildHabitsTab(BuildContext context, double bottomClearance) {
    final palette = context.palette;
    final stats = _stats;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      scrollCacheExtent: const ScrollCacheExtent.pixels(360),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, bottomClearance + 24),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListenableBuilder(
                      listenable: _preferences.displayNameListenable,
                      builder: (context, _) {
                        return Text(
                          _preferences.greeting,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                            color: palette.textPrimary,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    _LiveDigitalClock(preferences: _preferences),
                    const SizedBox(height: 22),
                    _TodayProgressCard(
                      completedHabits: stats.completedHabitsToday,
                      totalHabits: _habits.length,
                      progress: stats.todayProgress,
                    ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My habits',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_habits.length} ${_habits.length == 1 ? 'habit' : 'habits'}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        GlassButton(
                          height: 40,
                          borderRadius: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          onPressed: _openAddHabit,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_rounded, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Add habit',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
              if (_isLoading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_habits.isEmpty)
                SliverToBoxAdapter(
                  child: _EmptyState(onCreateHabit: _openAddHabit),
                )
              else
                SliverList.builder(
                  itemCount: _habits.length,
                  itemBuilder: (context, index) {
                    final habit = _habits[index];
                    final habitId = habit.id;
                    final habitStats =
                        habitId != null ? stats.habitStats[habitId] : null;
                    if (habitStats == null) {
                      return const SizedBox.shrink();
                    }

                    return RepaintBoundary(
                      key: ValueKey<int>(habitId!),
                      child: _HabitCard(
                        habit: habit,
                        habitStats: habitStats,
                        last7DayKeys: stats.last7DayKeys,
                        last7DayLabels: stats.last7DayLabels,
                        last7DayNumbers: stats.last7DayNumbers,
                        onEdit: () => _editHabit(habit),
                        onDelete: () => _deleteHabit(habit),
                        onComplete: () => _completeHabit(habit),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsTab(BuildContext context, double bottomClearance) {
    final palette = context.palette;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, bottomClearance + 24),
          sliver: SliverList.list(
            children: [
              Text(
                'Insights',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Streaks, consistency, and activity history',
                style: TextStyle(
                  fontSize: 13,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _StatisticsDashboard(
                  stats: _stats,
                  activeHabits: _habits.length,
                ),
                const SizedBox(height: 16),
                _MonthlyHeatmap(
                  completedCountByDay: _stats.completedCountByDay,
                  totalHabits: _habits.length,
                  today: _stats.todayDate,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final navClearance = GlassNavigationBar.totalClearanceFor(context);

    return Scaffold(
      extendBody: true,
      bottomNavigationBar: GlassNavigationBar(
        items: _navItems,
        selectedIndex: _selectedTab,
        onSelected: _selectTab,
      ),
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedTab,
          children: [
            RepaintBoundary(
              child: _buildHabitsTab(context, navClearance),
            ),
            if (_visitedTabs[1])
              RepaintBoundary(
                child: _buildInsightsTab(context, navClearance),
              )
            else
              const SizedBox.shrink(),
            if (_visitedTabs[2])
              RepaintBoundary(
                child: SettingsScreen(
                  preferences: _preferences,
                  embedded: true,
                  bottomPadding: navClearance + 24,
                ),
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class _HabitDerivedStats {
  final Color color;
  final int todayCount;
  final int streak;
  final Set<String> completedDays;

  const _HabitDerivedStats({
    required this.color,
    required this.todayCount,
    required this.streak,
    required this.completedDays,
  });
}

class _DashboardStats {
  final DateTime todayDate;
  final String todayKey;
  final List<String> last7DayKeys;
  final List<String> last7DayLabels;
  final List<int> last7DayNumbers;
  final List<int> last7DayCounts;
  final int maxWeeklyActivity;
  final double weeklyRate;
  final int completedHabitsToday;
  final double todayProgress;
  final int totalCompletions;
  final int bestStreak;
  final Map<int, _HabitDerivedStats> habitStats;
  final Map<String, int> completedCountByDay;

  const _DashboardStats({
    required this.todayDate,
    required this.todayKey,
    required this.last7DayKeys,
    required this.last7DayLabels,
    required this.last7DayNumbers,
    required this.last7DayCounts,
    required this.maxWeeklyActivity,
    required this.weeklyRate,
    required this.completedHabitsToday,
    required this.todayProgress,
    required this.totalCompletions,
    required this.bestStreak,
    required this.habitStats,
    required this.completedCountByDay,
  });

  factory _DashboardStats.empty(DateTime now) {
    return _DashboardStats.compute(
      habits: const [],
      history: const {},
      now: now,
    );
  }

  factory _DashboardStats.compute({
    required List<Habit> habits,
    required Map<int, Map<String, int>> history,
    required DateTime now,
  }) {
    final todayDate = DateTime(now.year, now.month, now.day);
    final todayKey = StreakService.formatDate(todayDate);

    final last7DayKeys = List<String>.filled(7, '', growable: false);
    final last7DayLabels = List<String>.filled(7, '', growable: false);
    final last7DayNumbers = List<int>.filled(7, 0, growable: false);

    for (int i = 0; i < 7; i++) {
      // Calendar-day subtraction avoids DST hour-shift bugs.
      final day =
          DateTime(todayDate.year, todayDate.month, todayDate.day - (6 - i));
      last7DayKeys[i] = StreakService.formatDate(day);
      last7DayLabels[i] = _weekdayFormat.format(day);
      last7DayNumbers[i] = day.day;
    }

    final habitStats = <int, _HabitDerivedStats>{};
    final completedCountByDay = <String, int>{};

    int completedHabitsToday = 0;
    int totalCompletions = 0;
    int bestStreak = 0;

    for (final habit in habits) {
      final habitId = habit.id;
      if (habitId == null) continue;

      final habitHistory = history[habitId] ?? const <String, int>{};
      final target = habit.dailyTarget;
      final completedDays = StreakService.getCompletedDays(habitHistory, target);

      final todayCount = habitHistory[todayKey] ?? 0;
      if (todayCount >= target) {
        completedHabitsToday++;
      }

      for (final count in habitHistory.values) {
        totalCompletions += count;
      }

      for (final dayKey in completedDays) {
        completedCountByDay[dayKey] = (completedCountByDay[dayKey] ?? 0) + 1;
      }

      final habitBestStreak = StreakService.calculateBestStreak(completedDays);
      if (habitBestStreak > bestStreak) {
        bestStreak = habitBestStreak;
      }

      habitStats[habitId] = _HabitDerivedStats(
        color: AppColors.parseHex(habit.color),
        todayCount: todayCount,
        streak: StreakService.calculateStreak(
          completedDays: completedDays,
          today: todayDate,
        ),
        completedDays: completedDays,
      );
    }

    final last7DayCounts = List<int>.filled(7, 0, growable: false);
    int weeklyTotalCompleted = 0;
    int maxWeeklyActivity = 1;

    for (int i = 0; i < 7; i++) {
      final count = completedCountByDay[last7DayKeys[i]] ?? 0;
      last7DayCounts[i] = count;
      weeklyTotalCompleted += count;
      if (count > maxWeeklyActivity) {
        maxWeeklyActivity = count;
      }
    }

    final habitCount = habits.length;
    final todayProgress =
        habitCount == 0 ? 0.0 : completedHabitsToday / habitCount;
    final weeklyRate =
        habitCount == 0 ? 0.0 : weeklyTotalCompleted / (habitCount * 7);

    return _DashboardStats(
      todayDate: todayDate,
      todayKey: todayKey,
      last7DayKeys: last7DayKeys,
      last7DayLabels: last7DayLabels,
      last7DayNumbers: last7DayNumbers,
      last7DayCounts: last7DayCounts,
      maxWeeklyActivity: maxWeeklyActivity,
      weeklyRate: weeklyRate,
      completedHabitsToday: completedHabitsToday,
      todayProgress: todayProgress,
      totalCompletions: totalCompletions,
      bestStreak: bestStreak,
      habitStats: habitStats,
      completedCountByDay: completedCountByDay,
    );
  }
}

class _TodayProgressCard extends StatelessWidget {
  final int completedHabits;
  final int totalHabits;
  final double progress;

  const _TodayProgressCard({
    required this.completedHabits,
    required this.totalHabits,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return RepaintBoundary(
      child: GlassSurface(
        borderRadius: AppTheme.heroCardRadius,
        color: palette.heroBackground,
        borderColor: palette.heroBorder,
        padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "TODAY'S PROGRESS",
            style: TextStyle(
              color: palette.heroTextSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            builder: (context, animatedProgress, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${(animatedProgress * 100).round()}%',
                        style: TextStyle(
                          color: palette.heroTextPrimary,
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            '$completedHabits of $totalHabits habits completed',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.heroTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: animatedProgress,
                      minHeight: 7,
                      backgroundColor: palette.heroProgressTrack,
                      valueColor: const AlwaysStoppedAnimation(AppColors.sky),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 13),
          Text(
            'Start small. Stay consistent.',
            style: TextStyle(
              color: palette.heroTextSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreateHabit;

  const _EmptyState({required this.onCreateHabit});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GlassSurface(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      child: Column(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: AppColors.sky.withValues(
                alpha: palette.isDark ? 0.14 : 0.11,
              ),
              borderRadius: BorderRadius.circular(AppTheme.controlRadius),
              border: Border.all(
                color: AppColors.sky.withValues(
                  alpha: palette.isDark ? 0.28 : 0.18,
                ),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 26,
              color: AppColors.sky,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'A fresh start!',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You haven’t added any habits yet.\nCreate your first habit and start building\na better routine.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          GlassPressScale(
            child: FilledButton.icon(
              onPressed: onCreateHabit,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create your first habit'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.sky,
                foregroundColor: AppColors.readableOnColor(AppColors.sky),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  final Habit habit;
  final _HabitDerivedStats habitStats;
  final List<String> last7DayKeys;
  final List<String> last7DayLabels;
  final List<int> last7DayNumbers;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onComplete;

  const _HabitCard({
    required this.habit,
    required this.habitStats,
    required this.last7DayKeys,
    required this.last7DayLabels,
    required this.last7DayNumbers,
    required this.onEdit,
    required this.onDelete,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = habitStats.color;
    final count = habitStats.todayCount;
    final isComplete = count >= habit.dailyTarget;
    final progress = habit.dailyTarget > 0
        ? (count / habit.dailyTarget).clamp(0.0, 1.0)
        : 0.0;
    final completedDays = habitStats.completedDays;

    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      borderColor: isComplete
          ? color.withValues(alpha: palette.isDark ? 0.34 : 0.42)
          : palette.glassBorder,
      child: Column(
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 4,
                height: 76,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$count / ${habit.dailyTarget} completed today',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: progress),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return LinearProgressIndicator(
                            value: value,
                            minHeight: 4,
                            backgroundColor: palette.secondarySurface,
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          color: AppColors.orange,
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${habitStats.streak} day streak',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: palette.textSecondary,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: palette.textPrimary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Edit',
                          style: TextStyle(color: palette.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: palette.danger,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Delete',
                          style: TextStyle(color: palette.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              GlassPressScale(
                enabled: !isComplete,
                pressedScale: 0.9,
                child: IconButton.filled(
                  onPressed: isComplete ? null : onComplete,
                  style: IconButton.styleFrom(
                    backgroundColor: color.withValues(
                      alpha: palette.isDark ? 0.16 : 0.14,
                    ),
                    disabledBackgroundColor: AppColors.leaf.withValues(
                      alpha: palette.isDark ? 0.16 : 0.13,
                    ),
                    foregroundColor: color,
                    disabledForegroundColor: AppColors.leaf,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: (isComplete ? AppColors.leaf : color).withValues(
                          alpha: palette.isDark ? 0.3 : 0.22,
                        ),
                        width: 1,
                      ),
                    ),
                  ),
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      isComplete ? Icons.check_rounded : Icons.add_rounded,
                      key: ValueKey<bool>(isComplete),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final isDayComplete = completedDays.contains(last7DayKeys[index]);
              final isToday = index == 6;

              return Column(
                children: [
                  Text(
                    last7DayLabels[index],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                      color: isToday
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 32,
                    width: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDayComplete ? color : palette.secondarySurface,
                      border: isToday
                          ? Border.all(
                              color: isDayComplete
                                  ? palette.textPrimary
                                  : palette.textPrimary.withValues(alpha: 0.72),
                              width: 1.5,
                            )
                          : (isDayComplete
                              ? null
                              : Border.all(
                                  color: palette.glassBorder,
                                  width: 1,
                                )),
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: isDayComplete
                            ? Icon(
                                Icons.check_rounded,
                                key: const ValueKey('done'),
                                color: AppColors.readableOnColor(color),
                                size: 17,
                              )
                            : Text(
                                '${last7DayNumbers[index]}',
                                key: ValueKey<int>(last7DayNumbers[index]),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: palette.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _StatisticsDashboard extends StatelessWidget {
  final _DashboardStats stats;
  final int activeHabits;

  const _StatisticsDashboard({
    required this.stats,
    required this.activeHabits,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final weeklyPercent = (stats.weeklyRate * 100).round();
    final activity = stats.last7DayCounts;
    final maxActivity = stats.maxWeeklyActivity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _StatCard(
              title: 'Total completions',
              value: '${stats.totalCompletions}',
              subtitle: 'All-time activities',
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.sky,
            ),
            const SizedBox(width: 12),
            _StatCard(
              title: 'Best streak',
              value: '${stats.bestStreak}',
              subtitle: 'Consecutive days',
              icon: Icons.local_fire_department_rounded,
              color: AppColors.orange,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatCard(
              title: 'Weekly success',
              value: '$weeklyPercent%',
              subtitle: 'Last seven days',
              icon: Icons.trending_up_rounded,
              color: AppColors.leaf,
            ),
            const SizedBox(width: 12),
            _StatCard(
              title: 'Active habits',
              value: '$activeHabits',
              subtitle: 'Your current habits',
              icon: Icons.track_changes_rounded,
              color: AppColors.violet,
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassSurface(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weekly activity',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Habits completed each day',
                style: TextStyle(
                  fontSize: 12,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 125,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(7, (index) {
                    final count = activity[index];
                    final barHeight =
                        count == 0 ? 5.0 : 75.0 * count / maxActivity;
                    final isToday = index == 6;

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 10,
                            color: palette.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 7),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          width: 22,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: count == 0
                                ? palette.secondarySurface
                                : (isToday
                                    ? palette.textPrimary
                                    : AppColors.sky),
                            borderRadius: BorderRadius.circular(6),
                            border: count == 0
                                ? Border.all(
                                    color: palette.glassBorder,
                                    width: 1,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          stats.last7DayLabels[index],
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isToday ? FontWeight.w800 : FontWeight.w500,
                            color: isToday
                                ? palette.textPrimary
                                : palette.textSecondary,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Expanded(
      child: GlassSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: palette.isDark ? 0.14 : 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: color.withValues(alpha: palette.isDark ? 0.25 : 0.18),
                  width: 1,
                ),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(height: 15),
            Text(
              value,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Isolated stateful widget so navigating months only rebuilds the calendar
/// card instead of the entire dashboard.
class _MonthlyHeatmap extends StatefulWidget {
  final Map<String, int> completedCountByDay;
  final int totalHabits;
  final DateTime today;

  const _MonthlyHeatmap({
    required this.completedCountByDay,
    required this.totalHabits,
    required this.today,
  });

  @override
  State<_MonthlyHeatmap> createState() => _MonthlyHeatmapState();
}

class _MonthlyHeatmapState extends State<_MonthlyHeatmap> {
  static const List<String> _dayHeaders = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    _displayedMonth = DateTime(widget.today.year, widget.today.month);
  }

  Color _heatmapColor(int completed, int total, List<Color> ramp) {
    if (completed == 0 || total == 0) {
      return ramp[0];
    }

    final ratio = completed / total;
    if (ratio <= 0.25) return ramp[1];
    if (ratio <= 0.50) return ramp[2];
    if (ratio <= 0.75) return ramp[3];
    return ramp[4];
  }

  Color _heatmapTextColor({
    required bool isFuture,
    required int completed,
    required int totalHabits,
    required Color cellColor,
    required AppPalette palette,
  }) {
    if (isFuture) return palette.textDisabled;
    if (completed == 0 || totalHabits == 0) return palette.textSecondary;
    if (palette.isDark && completed / totalHabits > 0.75) {
      return AppColors.darkBackground;
    }
    return AppColors.readableOnColor(cellColor);
  }

  Widget _buildDayCell({
    required int day,
    required DateTime today,
    required int totalHabits,
    required String yearMonthPrefix,
    required AppPalette palette,
  }) {
    final dateKey = '$yearMonthPrefix${day.toString().padLeft(2, '0')}';
    final completed = widget.completedCountByDay[dateKey] ?? 0;
    final date = DateTime(_displayedMonth.year, _displayedMonth.month, day);
    final isFuture = date.isAfter(today);
    final isToday = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    final cellColor = isFuture
        ? palette.heatmapFutureColor
        : _heatmapColor(completed, totalHabits, palette.heatmapColors);

    return Expanded(
      child: AspectRatio(
        aspectRatio: 1,
        child: Tooltip(
          message: isFuture
              ? 'Future date'
              : '$completed of $totalHabits habits completed',
          child: Container(
            margin: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: cellColor,
              borderRadius: BorderRadius.circular(8),
              border: isToday
                  ? Border.all(color: palette.textPrimary, width: 1.5)
                  : (completed == 0 && !isFuture
                      ? Border.all(color: palette.glassBorder, width: 0.75)
                      : null),
            ),
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: _heatmapTextColor(
                    isFuture: isFuture,
                    completed: completed,
                    totalHabits: totalHabits,
                    cellColor: cellColor,
                    palette: palette,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final today = widget.today;
    final totalHabits = widget.totalHabits;
    final firstDay = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final leadingEmptyDays = firstDay.weekday - 1;
    final rowCount = (leadingEmptyDays + daysInMonth + 6) ~/ 7;

    final isCurrentMonth = _displayedMonth.year == today.year &&
        _displayedMonth.month == today.month;
    final canGoForward = _displayedMonth.year < today.year ||
        (_displayedMonth.year == today.year &&
            _displayedMonth.month < today.month);

    final yearMonthPrefix =
        '${_displayedMonth.year.toString().padLeft(4, '0')}-'
        '${_displayedMonth.month.toString().padLeft(2, '0')}-';

    return RepaintBoundary(
      child: GlassSurface(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly activity',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your habit completion calendar',
            style: TextStyle(
              fontSize: 12,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _displayedMonth = DateTime(
                      _displayedMonth.year,
                      _displayedMonth.month - 1,
                    );
                  });
                },
                icon: const Icon(Icons.chevron_left_rounded),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  _monthYearFormat.format(_displayedMonth),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: canGoForward
                    ? () {
                        setState(() {
                          _displayedMonth = DateTime(
                            _displayedMonth.year,
                            _displayedMonth.month + 1,
                          );
                        });
                      }
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: _dayHeaders
                .map(
                  (label) => Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 8),
          // Plain Column/Row grid avoids GridView shrinkWrap layout overhead.
          Column(
            children: List.generate(rowCount, (row) {
              return Padding(
                padding: EdgeInsets.only(top: row == 0 ? 0 : 2),
                child: Row(
                  children: [
                    for (int col = 0; col < 7; col++) ...[
                      if (col > 0) const SizedBox(width: 2),
                      if (row * 7 + col - leadingEmptyDays + 1 < 1 ||
                          row * 7 + col - leadingEmptyDays + 1 > daysInMonth)
                        const Expanded(child: SizedBox.shrink())
                      else
                        _buildDayCell(
                          day: row * 7 + col - leadingEmptyDays + 1,
                          today: today,
                          totalHabits: totalHabits,
                          yearMonthPrefix: yearMonthPrefix,
                          palette: palette,
                        ),
                    ],
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Less',
                style: TextStyle(
                  fontSize: 10,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(width: 7),
              for (int i = 0; i < palette.heatmapColors.length; i++)
                Container(
                  height: 12,
                  width: 12,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: palette.heatmapColors[i],
                    borderRadius: BorderRadius.circular(3),
                    border: i == 0
                        ? Border.all(color: palette.glassBorder, width: 0.75)
                        : null,
                  ),
                ),
              Text(
                'More',
                style: TextStyle(
                  fontSize: 10,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          if (!isCurrentMonth) ...[
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _displayedMonth = DateTime(today.year, today.month);
                  });
                },
                child: const Text('Back to current month'),
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }
}

/// Prominent centered live digital clock widget. Isolated in its own
/// RepaintBoundary + StatefulWidget so second ticks only repaint the readout.
class _LiveDigitalClock extends StatefulWidget {
  final AppPreferences preferences;

  const _LiveDigitalClock({required this.preferences});

  @override
  State<_LiveDigitalClock> createState() => _LiveDigitalClockState();
}

class _LiveDigitalClockState extends State<_LiveDigitalClock>
    with WidgetsBindingObserver {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _now = DateTime.now();
    _scheduleNextTick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
      _scheduleNextTick();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _timer?.cancel();
    }
  }

  void _scheduleNextTick() {
    _timer?.cancel();
    final now = DateTime.now();
    final delayMs = 1000 - now.millisecond;

    _timer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _scheduleNextTick();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return RepaintBoundary(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ListenableBuilder(
                listenable: widget.preferences.use24HourFormatListenable,
                builder: (context, _) {
                  final formatted = AppPreferences.formatClockTime(
                    _now,
                    use24Hour: widget.preferences.use24HourFormat,
                  );

                  return Text(
                    formatted,
                    key: const Key('live_digital_clock'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      height: 1.05,
                      color: palette.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
