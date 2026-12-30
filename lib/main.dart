import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/app_preferences.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPreferences.instance.load();
  runApp(HabitTrackerApp(preferences: AppPreferences.instance));
}

class HabitTrackerApp extends StatelessWidget {
  final AppPreferences? preferences;

  const HabitTrackerApp({super.key, this.preferences});

  @override
  Widget build(BuildContext context) {
    final appPreferences = preferences ?? AppPreferences.instance;

    return ListenableBuilder(
      listenable: appPreferences.themeModeListenable,
      builder: (context, _) {
        return MaterialApp(
          title: 'Habit Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: appPreferences.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 220),
          themeAnimationCurve: Curves.easeOutCubic,
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemOverlayStyleFor(brightness),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeScreen(preferences: appPreferences),
        );
      },
    );
  }
}
