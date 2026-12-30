import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized controller for persistent user preferences backed by
/// SharedPreferences.
class AppPreferences extends ChangeNotifier {
  AppPreferences._()
      : _themeMode = ValueNotifier<ThemeMode>(ThemeMode.system),
        _displayName = ValueNotifier<String>(''),
        _use24HourFormat = ValueNotifier<bool>(false);

  static final AppPreferences instance = AppPreferences._();

  /// Creates an isolated preferences instance for tests.
  @visibleForTesting
  AppPreferences.forTest({
    ThemeMode initialThemeMode = ThemeMode.system,
    String initialDisplayName = '',
    bool initialUse24HourFormat = false,
  })  : _themeMode = ValueNotifier<ThemeMode>(initialThemeMode),
        _displayName = ValueNotifier<String>(
          normalizeDisplayName(initialDisplayName),
        ),
        _use24HourFormat = ValueNotifier<bool>(initialUse24HourFormat);

  static const String themeModeKey = 'theme_mode';
  static const String displayNameKey = 'display_name';
  static const String use24HourFormatKey = 'use_24_hour_clock';

  static const String defaultGreetingName = 'THERE';
  static const int maxDisplayNameLength = 32;

  final ValueNotifier<ThemeMode> _themeMode;
  final ValueNotifier<String> _displayName;
  final ValueNotifier<bool> _use24HourFormat;
  bool _loaded = false;

  ValueListenable<ThemeMode> get themeModeListenable => _themeMode;
  ValueListenable<String> get displayNameListenable => _displayName;
  ValueListenable<bool> get use24HourFormatListenable => _use24HourFormat;

  ThemeMode get themeMode => _themeMode.value;
  String get displayName => _displayName.value;
  bool get use24HourFormat => _use24HourFormat.value;

  String get greeting => formatGreeting(_displayName.value);

  static String serializeThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }

  static ThemeMode deserializeThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String normalizeDisplayName(String? value) {
    if (value == null) return '';
    final collapsed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (collapsed.length <= maxDisplayNameLength) return collapsed;
    return collapsed.substring(0, maxDisplayNameLength).trimRight();
  }

  static String formatGreeting(String? displayName) {
    final normalized = normalizeDisplayName(displayName);
    final label = normalized.isEmpty ? defaultGreetingName : normalized;
    return 'HELLO, ${label.toUpperCase()}';
  }

  static String formatClockTime(
    DateTime dateTime, {
    required bool use24Hour,
  }) {
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final second = dateTime.second.toString().padLeft(2, '0');

    if (use24Hour) {
      final hour = dateTime.hour.toString().padLeft(2, '0');
      return '$hour:$minute:$second';
    }

    final rawHour = dateTime.hour % 12;
    final hour12 = (rawHour == 0 ? 12 : rawHour).toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute:$second $period';
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = deserializeThemeMode(prefs.getString(themeModeKey));
      final savedName = normalizeDisplayName(prefs.getString(displayNameKey));
      final savedUse24Hour = prefs.getBool(use24HourFormatKey) ?? false;

      bool changed = false;

      if (savedTheme != _themeMode.value) {
        _themeMode.value = savedTheme;
        changed = true;
      }

      if (savedName != _displayName.value) {
        _displayName.value = savedName;
        changed = true;
      }

      if (savedUse24Hour != _use24HourFormat.value) {
        _use24HourFormat.value = savedUse24Hour;
        changed = true;
      }

      if (changed) {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Could not load app preferences: $e');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode.value) return;

    _themeMode.value = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(themeModeKey, serializeThemeMode(mode));
    } catch (e) {
      debugPrint('Could not save theme preference: $e');
    }
  }

  Future<void> setDisplayName(String name) async {
    final normalized = normalizeDisplayName(name);
    if (normalized == _displayName.value) return;

    _displayName.value = normalized;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      if (normalized.isEmpty) {
        await prefs.remove(displayNameKey);
      } else {
        await prefs.setString(displayNameKey, normalized);
      }
    } catch (e) {
      debugPrint('Could not save display name: $e');
    }
  }

  Future<void> setUse24HourFormat(bool use24Hour) async {
    if (use24Hour == _use24HourFormat.value) return;

    _use24HourFormat.value = use24Hour;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(use24HourFormatKey, use24Hour);
    } catch (e) {
      debugPrint('Could not save clock format preference: $e');
    }
  }

  @override
  void dispose() {
    _themeMode.dispose();
    _displayName.dispose();
    _use24HourFormat.dispose();
    super.dispose();
  }
}
