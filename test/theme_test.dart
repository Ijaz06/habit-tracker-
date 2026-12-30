import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habbit_tracker/database/database_helper.dart';
import 'package:habbit_tracker/main.dart';
import 'package:habbit_tracker/models/habit.dart';
import 'package:habbit_tracker/screens/add_habbit_screen.dart';
import 'package:habbit_tracker/screens/home_screen.dart';
import 'package:habbit_tracker/services/app_preferences.dart';
import 'package:habbit_tracker/utils/app_colors.dart';
import 'package:habbit_tracker/utils/app_theme.dart';
import 'package:habbit_tracker/widgets/liquid_glass.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> _pumpUntilLoaded(WidgetTester tester) async {
  for (int i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Directory testDbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDbDir = await Directory.systemTemp.createTemp('habbit_tracker_theme_');
    await databaseFactory.setDatabasesPath(testDbDir.path);
  });

  tearDownAll(() async {
    await DatabaseHelper.instance.closeForTest();
    if (await testDbDir.exists()) {
      await testDbDir.delete(recursive: true);
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Liquid Glass theme palette & persistence tests', () {
    test('AMOLED Liquid Glass dark palette matches exact required tokens', () {
      final p = AppTheme.darkPalette;
      expect(p.background, const Color(0xFF000000));
      expect(p.secondarySurface, const Color(0xFF151515));
      expect(p.glassBorder, const Color(0x1FFFFFFF));
      expect(p.textPrimary, const Color(0xFFFFFFFF));
      expect(p.textSecondary, const Color(0xFFA1A1AA));
      expect(p.textDisabled, const Color(0xFF666666));
      expect(
        AppTheme.darkTheme.scaffoldBackgroundColor,
        const Color(0xFF000000),
      );
      expect(
        AppTheme.darkTheme.dialogTheme.backgroundColor,
        const Color(0xFF111111),
      );
      expect(
        AppTheme.darkTheme.timePickerTheme.backgroundColor,
        const Color(0xFF111111),
      );
      expect(
        AppTheme.darkTheme.popupMenuTheme.color,
        const Color(0xFF151515),
      );
      expect(
        AppTheme.darkTheme.snackBarTheme.backgroundColor,
        const Color(0xFF151515),
      );
    });

    test('Existing habit color palette is preserved', () {
      expect(AppColors.habitColors, const [
        AppColors.sky,
        AppColors.leaf,
        AppColors.sun,
        AppColors.rose,
        AppColors.violet,
        AppColors.orange,
        AppColors.teal,
        AppColors.slate,
      ]);
      expect(
        AppColors.readableOnColor(AppColors.sun),
        const Color(0xFF111111),
      );
      expect(AppColors.readableOnColor(AppColors.violet), Colors.white);
    });

    test('AppPreferences defaults to system and persists theme changes',
        () async {
      final prefs = AppPreferences.forTest();
      await prefs.load();
      expect(prefs.themeMode, ThemeMode.system);

      await prefs.setThemeMode(ThemeMode.dark);
      expect(prefs.themeMode, ThemeMode.dark);

      final restarted = AppPreferences.forTest();
      await restarted.load();
      expect(restarted.themeMode, ThemeMode.dark);

      await restarted.setThemeMode(ThemeMode.light);
      final restartedLight = AppPreferences.forTest();
      await restartedLight.load();
      expect(restartedLight.themeMode, ThemeMode.light);
    });

    test('Invalid stored value falls back to ThemeMode.system', () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'unexpected'});
      final prefs = AppPreferences.forTest();
      await prefs.load();
      expect(prefs.themeMode, ThemeMode.system);
    });

    testWidgets('System mode follows platform brightness changes',
        (tester) async {
      addTearDown(
        tester.platformDispatcher.clearPlatformBrightnessTestValue,
      );

      final prefs = AppPreferences.forTest(initialThemeMode: ThemeMode.system);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

      await tester.pumpWidget(HabitTrackerApp(preferences: prefs));
      await _pumpUntilLoaded(tester);

      var scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      var context = tester.element(find.byType(Scaffold));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(
        Theme.of(context).scaffoldBackgroundColor,
        const Color(0xFF000000),
      );
      expect(scaffold.backgroundColor, isNull);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      context = tester.element(find.byType(Scaffold));
      expect(Theme.of(context).brightness, Brightness.light);
      expect(Theme.of(context).scaffoldBackgroundColor, AppColors.background);
    });

    testWidgets(
        'Glass bottom navigation switches Habits, Insights, and Settings themes',
        (tester) async {
      final prefsController = AppPreferences.forTest();
      await tester.pumpWidget(HabitTrackerApp(preferences: prefsController));
      await _pumpUntilLoaded(tester);

      expect(find.byType(GlassNavigationBar), findsOneWidget);
      expect(find.byTooltip('Habits'), findsOneWidget);
      expect(find.byTooltip('Insights'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);

      // Verify active tab shows icon + label while inactive tabs stay icon-only.
      final navFinder = find.byType(GlassNavigationBar);
      expect(
        find.descendant(of: navFinder, matching: find.text('Habits')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navFinder, matching: find.text('Insights')),
        findsNothing,
      );
      expect(
        find.descendant(of: navFinder, matching: find.text('Settings')),
        findsNothing,
      );

      // Verify floating nav bar respects left, right, and bottom margins and uses blur.
      final navSurface = find.descendant(
        of: navFinder,
        matching: find.byType(BackdropFilter),
      );
      expect(navSurface, findsOneWidget);
      final navRect = tester.getRect(navSurface);
      final viewSize =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(navRect.left, greaterThanOrEqualTo(24.0));
      expect(viewSize.width - navRect.right, greaterThanOrEqualTo(24.0));
      expect(viewSize.height - navRect.bottom, greaterThan(0.0));
      expect(navRect.center.dx, closeTo(viewSize.width / 2, 1.0));

      // Verify zero overflow on compact 360px phone width across all tabs.
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 780);
      await tester.pumpAndSettle();

      // Navigate to Insights tab.
      await tester.tap(find.byTooltip('Insights'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: navFinder, matching: find.text('Insights')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navFinder, matching: find.text('Habits')),
        findsNothing,
      );
      expect(find.text('Weekly activity'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Monthly activity'),
        find.byType(CustomScrollView).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monthly activity'), findsOneWidget);

      // Navigate to Settings tab and switch theme modes.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: navFinder, matching: find.text('Settings')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navFinder, matching: find.text('Insights')),
        findsNothing,
      );

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.text('Dark'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();

      expect(find.text('System default'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(prefsController.themeMode, ThemeMode.dark);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
        const Color(0xFF000000),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(prefsController.themeMode, ThemeMode.light);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
        AppColors.background,
      );
      expect(prefs.getString('theme_mode'), 'light');

      await tester.tap(find.text('System default'));
      await tester.pumpAndSettle();
      expect(prefsController.themeMode, ThemeMode.system);
      expect(prefs.getString('theme_mode'), 'system');
    });

    testWidgets(
        'Add/Edit habit, reminder pickers, and glass delete dialog render cleanly in dark and light modes',
        (tester) async {
      int? habitId;
      await tester.runAsync(() async {
        habitId = await DatabaseHelper.instance.insertHabit(
          const Habit(
            name: 'AMOLED Theme Test Habit',
            dailyTarget: 2,
            color: '#FFC800',
            createdAt: '2026-12-30T08:00:00.000',
            reminderEnabled: true,
            reminderType: 'interval',
            reminderIntervalMinutes: 90,
          ),
        );
      });
      addTearDown(() async {
        final id = habitId;
        if (id != null) {
          await DatabaseHelper.instance.deleteHabit(id);
        }
      });

      final prefsController =
          AppPreferences.forTest(initialThemeMode: ThemeMode.dark);
      await tester.pumpWidget(HabitTrackerApp(preferences: prefsController));
      await _pumpUntilLoaded(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('AMOLED Theme Test Habit'), findsOneWidget);

      // Verify popup menu & floating glass delete dialog in dark mode.
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete habit?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Open Edit Habit screen in dark mode & open interval time picker.
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.byType(AddHabitScreen), findsOneWidget);
      expect(find.text('Edit habit'), findsOneWidget);

      final startTimeTile = find.text('Start time');
      await tester.dragUntilVisible(
        startTimeTile,
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1 hour 30 minutes'), findsWidgets);
      await tester.tap(startTimeTile);
      await tester.pumpAndSettle();
      expect(find.text('Choose reminder start time'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Switch to light mode and verify AddHabitScreen updates cleanly.
      await prefsController.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      final editContext = tester.element(find.byType(AddHabitScreen));
      expect(Theme.of(editContext).brightness, Brightness.light);
      expect(
        Theme.of(editContext).scaffoldBackgroundColor,
        AppColors.background,
      );
    });
  });
}
