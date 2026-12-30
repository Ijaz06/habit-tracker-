import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habbit_tracker/database/database_helper.dart';
import 'package:habbit_tracker/main.dart';
import 'package:habbit_tracker/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory testDbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDbDir = await Directory.systemTemp.createTemp('habbit_tracker_widget_');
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

  testWidgets('Habit Tracker launches successfully', (tester) async {
    await tester.pumpWidget(const HabitTrackerApp());
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
