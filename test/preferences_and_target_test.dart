import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habbit_tracker/database/database_helper.dart';
import 'package:habbit_tracker/main.dart';
import 'package:habbit_tracker/models/habit.dart';
import 'package:habbit_tracker/screens/add_habbit_screen.dart';
import 'package:habbit_tracker/screens/home_screen.dart';
import 'package:habbit_tracker/services/app_preferences.dart';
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
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (int i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _pumpUntilGone(WidgetTester tester, Finder finder) async {
  for (int i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isEmpty) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  late Directory testDbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDbDir = await Directory.systemTemp.createTemp('habbit_tracker_prefs_');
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

  group('Preferences & clock formatting tests', () {
    test('Default greeting is HELLO, THERE and handles empty/whitespace names',
        () {
      expect(AppPreferences.formatGreeting(null), 'HELLO, THERE');
      expect(AppPreferences.formatGreeting(''), 'HELLO, THERE');
      expect(AppPreferences.formatGreeting('   '), 'HELLO, THERE');
      expect(AppPreferences.formatGreeting('Alex'), 'HELLO, ALEX');
      expect(AppPreferences.formatGreeting('  sarah   jane '), 'HELLO, SARAH JANE');
    });

    test('Clock formatting handles 12-hour and 24-hour boundaries accurately',
        () {
      final midnight = DateTime(2026, 12, 30, 0, 5, 9);
      final morning = DateTime(2026, 12, 30, 9, 30, 0);
      final noon = DateTime(2026, 12, 30, 12, 0, 15);
      final afternoon = DateTime(2026, 12, 30, 14, 45, 7);
      final lateNight = DateTime(2026, 12, 30, 23, 59, 59);

      expect(
        AppPreferences.formatClockTime(midnight, use24Hour: false),
        '12:05:09 AM',
      );
      expect(
        AppPreferences.formatClockTime(midnight, use24Hour: true),
        '00:05:09',
      );

      expect(
        AppPreferences.formatClockTime(morning, use24Hour: false),
        '09:30:00 AM',
      );
      expect(
        AppPreferences.formatClockTime(morning, use24Hour: true),
        '09:30:00',
      );

      expect(
        AppPreferences.formatClockTime(noon, use24Hour: false),
        '12:00:15 PM',
      );
      expect(
        AppPreferences.formatClockTime(noon, use24Hour: true),
        '12:00:15',
      );

      expect(
        AppPreferences.formatClockTime(afternoon, use24Hour: false),
        '02:45:07 PM',
      );
      expect(
        AppPreferences.formatClockTime(afternoon, use24Hour: true),
        '14:45:07',
      );

      expect(
        AppPreferences.formatClockTime(lateNight, use24Hour: false),
        '11:59:59 PM',
      );
      expect(
        AppPreferences.formatClockTime(lateNight, use24Hour: true),
        '23:59:59',
      );
    });

    test('Name and clock format persist via SharedPreferences across restarts',
        () async {
      final firstRun = AppPreferences.forTest();
      await firstRun.load();
      expect(firstRun.greeting, 'HELLO, THERE');
      expect(firstRun.use24HourFormat, isFalse);

      await firstRun.setDisplayName('Jordan');
      await firstRun.setUse24HourFormat(true);

      final secondRun = AppPreferences.forTest();
      await secondRun.load();
      expect(secondRun.displayName, 'Jordan');
      expect(secondRun.greeting, 'HELLO, JORDAN');
      expect(secondRun.use24HourFormat, isTrue);

      await secondRun.setDisplayName('   ');
      final thirdRun = AppPreferences.forTest();
      await thirdRun.load();
      expect(thirdRun.displayName, '');
      expect(thirdRun.greeting, 'HELLO, THERE');
    });

    testWidgets(
        'HomeScreen shows personalized greeting, live clock, and updates immediately from Settings',
        variant: TargetPlatformVariant.only(TargetPlatform.windows),
        (tester) async {
      final prefs = AppPreferences.forTest();
      await tester.pumpWidget(HabitTrackerApp(preferences: prefs));
      await _pumpUntilLoaded(tester);

      expect(find.text('HELLO, THERE'), findsOneWidget);
      expect(find.text('Good day 👋'), findsNothing);
      expect(find.byIcon(Icons.calendar_month_rounded), findsNothing);
      expect(find.byIcon(Icons.schedule_rounded), findsNothing);
      expect(find.byKey(const Key('live_digital_clock')), findsOneWidget);

      // Verify clock is horizontally centered and directly below the greeting.
      final greetingBottom = tester.getBottomLeft(find.text('HELLO, THERE')).dy;
      final clockRect =
          tester.getRect(find.byKey(const Key('live_digital_clock')));
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(clockRect.top, greaterThan(greetingBottom));
      expect(clockRect.center.dx, closeTo(screenWidth / 2, 1.0));

      // Verify clock stays centered on a compact phone width.
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(360, 780);
      await tester.pumpAndSettle();
      final phoneClockRect =
          tester.getRect(find.byKey(const Key('live_digital_clock')));
      expect(phoneClockRect.center.dx, closeTo(180.0, 1.0));
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.pumpAndSettle();

      // Default clock is 12-hour format (contains AM or PM).
      final initialClockText = tester
          .widget<Text>(find.byKey(const Key('live_digital_clock')))
          .data!;
      expect(
        RegExp(r'^\d{2}:\d{2}:\d{2} (AM|PM)$').hasMatch(initialClockText),
        isTrue,
      );

      // Open Settings, update display name and switch to 24-hour clock.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('display_name_field')),
        'Taylor',
      );
      await tester.tap(find.byKey(const Key('save_name_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Greeting updated to HELLO, TAYLOR'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.text('24-hour format'));
      await tester.pumpAndSettle();

      // Return to Habits tab and verify immediate updates.
      await tester.tap(find.byTooltip('Habits'));
      await tester.pumpAndSettle();

      expect(find.text('HELLO, TAYLOR'), findsOneWidget);
      final updatedClockText = tester
          .widget<Text>(find.byKey(const Key('live_digital_clock')))
          .data!;
      expect(RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(updatedClockText), isTrue);

      // Verify persisted values.
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString(AppPreferences.displayNameKey), 'Taylor');
      expect(sp.getBool(AppPreferences.use24HourFormatKey), isTrue);
    });
  });

  group('Unlimited daily target tests', () {
    testWidgets(
        'Can create, validate (>= 1), increment above 20, and edit targets > 20',
        variant: TargetPlatformVariant.only(TargetPlatform.windows),
        (tester) async {
      await tester.runAsync(() async {
        final existing = await DatabaseHelper.instance.getHabits();
        for (final habit in existing) {
          if (habit.name == 'Pushups' && habit.id != null) {
            await DatabaseHelper.instance.deleteHabit(habit.id!);
          }
        }
      });
      addTearDown(() async {
        final habits = await DatabaseHelper.instance.getHabits();
        for (final habit in habits) {
          if (habit.name == 'Pushups' && habit.id != null) {
            await DatabaseHelper.instance.deleteHabit(habit.id!);
          }
        }
      });

      final prefs = AppPreferences.forTest();
      await tester.pumpWidget(HabitTrackerApp(preferences: prefs));
      await _pumpUntilLoaded(tester);

      // Open Add Habit screen.
      await tester.tap(find.text('Add habit'));
      await tester.pumpAndSettle();

      expect(find.byType(AddHabitScreen), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Pushups',
      );

      final targetField = find.byKey(const Key('daily_target_field'));

      // Validate target cannot be 0.
      await tester.enterText(targetField, '0');
      await tester.pump();
      await tester.dragUntilVisible(
        find.text('Save habit'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await tester.tap(find.text('Save habit'));
      await tester.pumpAndSettle();
      expect(find.text('Daily target must be at least 1.'), findsOneWidget);

      // Enter a target > 20 and increment beyond it.
      await tester.dragUntilVisible(
        targetField,
        find.byType(ListView),
        const Offset(0, 250),
      );
      await tester.enterText(targetField, '25');
      await tester.pump();
      await tester.tap(find.byTooltip('Increase daily target'));
      await tester.pump();
      expect(tester.widget<TextField>(targetField).controller!.text, '26');

      await tester.tap(find.byTooltip('Decrease daily target'));
      await tester.pump();
      expect(tester.widget<TextField>(targetField).controller!.text, '25');

      // Save habit with target 25.
      await tester.dragUntilVisible(
        find.text('Save habit'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await tester.tap(find.text('Save habit'));
      await _pumpUntilGone(tester, find.byType(AddHabitScreen));
      await _pumpUntilFound(tester, find.text('0 / 25 completed today'));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Pushups'), findsOneWidget);
      expect(find.text('0 / 25 completed today'), findsOneWidget);

      // Increment completion once on the habit card and verify tracking.
      await tester.tap(
        find
            .descendant(
              of: find.byType(IconButton),
              matching: find.byIcon(Icons.add_rounded),
            )
            .first,
      );
      await _pumpUntilFound(tester, find.text('1 / 25 completed today'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('1 / 25 completed today'), findsOneWidget);

      // Edit the habit to an even larger target (150).
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      await tester.enterText(targetField, '150');
      await tester.pump();
      ScaffoldMessenger.of(
        tester.element(find.byType(AddHabitScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('Update habit'),
        find.byType(ListView),
        const Offset(0, -250),
      );
      await tester.tap(find.text('Update habit'));
      await _pumpUntilGone(tester, find.byType(AddHabitScreen));
      await _pumpUntilFound(tester, find.text('1 / 150 completed today'));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('1 / 150 completed today'), findsOneWidget);
    });

    test('Habit model & SQLite accept large positive targets', () async {
      final id = await DatabaseHelper.instance.insertHabit(
        const Habit(
          name: 'Hydration mL',
          dailyTarget: 2500,
          color: '#1CB0F6',
          createdAt: '2026-12-30T09:00:00.000',
        ),
      );
      try {
        final habits = await DatabaseHelper.instance.getHabits();
        final created = habits.firstWhere((h) => h.id == id);
        expect(created.dailyTarget, 2500);
      } finally {
        await DatabaseHelper.instance.deleteHabit(id);
      }
    });
  });
}
