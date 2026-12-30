import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const MethodChannel _timezoneChannel =
      MethodChannel('habbit_tracker/timezone');

  static const String _channelId = 'habit_reminders';
  static const String _payloadPrefix = 'habit:';

  // ID space layout (signed 32-bit int safe):
  // - Fixed reminder: habit.id
  // - Repeating interval slots: _intervalIdBase + habit.id * _maxSlotsPerDay + slot
  // - Legacy 7-day interval IDs (cleaned up automatically):
  //   habit.id * _legacyStride + dayOffset * 1000 + slot
  static const int _intervalIdBase = 100000;
  static const int _maxSlotsPerDay = 1440;
  static const int _legacyStride = 10000;

  static const Map<String, String> _timezoneAliases = {
    'Asia/Calcutta': 'Asia/Kolkata',
    'Asia/Katmandu': 'Asia/Kathmandu',
    'Asia/Saigon': 'Asia/Ho_Chi_Minh',
    'Asia/Rangoon': 'Asia/Yangon',
    'Europe/Kiev': 'Europe/Kyiv',
    'US/Eastern': 'America/New_York',
    'US/Central': 'America/Chicago',
    'US/Mountain': 'America/Denver',
    'US/Pacific': 'America/Los_Angeles',
  };
  static const NotificationDetails _notificationDetails =
      NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Habit Reminders',
      channelDescription: 'Daily reminders for your habits',
      icon: 'ic_notification',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initFuture;
  bool _initialized = false;
  Future<void> _operationChain = Future<void>.value();

  bool get _isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize() => ensureInitialized();

  Future<void> ensureInitialized() {
    if (_initialized) return Future<void>.value();
    final existing = _initFuture;
    if (existing != null) return existing;

    final future = _doInitialize();
    _initFuture = future;
    return future;
  }

  Future<void> _doInitialize() async {
    try {
      tz.initializeTimeZones();
      await _configureLocalTimezone();

      if (_isAndroidSupported) {
        const androidSettings =
            AndroidInitializationSettings('@mipmap/ic_launcher');
        const settings = InitializationSettings(android: androidSettings);
        await _notifications.initialize(settings: settings);
      }

      _initialized = true;
    } catch (e) {
      // Allow a subsequent call to retry initialization if setup failed.
      _initFuture = null;
      debugPrint('NotificationService init error: $e');
      rethrow;
    }
  }

  Future<void> _configureLocalTimezone() async {
    String? deviceTimezone;

    if (_isAndroidSupported) {
      try {
        deviceTimezone =
            await _timezoneChannel.invokeMethod<String>('getLocalTimezone');
      } catch (e) {
        debugPrint('Could not read device timezone: $e');
      }
    }

    final location = _resolveLocation(deviceTimezone);
    tz.setLocalLocation(location);
  }

  tz.Location _resolveLocation(String? timezoneId) {
    final locations = tz.timeZoneDatabase.locations;

    if (timezoneId != null && timezoneId.isNotEmpty) {
      if (locations.containsKey(timezoneId)) {
        return tz.getLocation(timezoneId);
      }

      final alias = _timezoneAliases[timezoneId];
      if (alias != null && locations.containsKey(alias)) {
        return tz.getLocation(alias);
      }
    }

    // Match the current system offset as a fallback before UTC.
    final nowOffset = DateTime.now().timeZoneOffset;
    for (final location in locations.values) {
      if (location.currentTimeZone.offset == nowOffset) {
        return location;
      }
    }

    return tz.UTC;
  }

  /// Serializes platform notification calls so the plugin's SharedPreferences
  /// schedule cache is never modified concurrently.
  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();

    _operationChain = _operationChain.then((_) async {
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

  Future<bool> requestPermissions() async {
    if (!_isAndroidSupported) return false;
    await ensureInitialized();

    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;

    final alreadyEnabled = await android.areNotificationsEnabled();
    if (alreadyEnabled == true) return true;

    final permission = await android.requestNotificationsPermission();
    return permission ?? false;
  }

  String _habitPrefix(int habitId) => '$_payloadPrefix$habitId|';

  String _fixedPayload(int habitId, String habitName, int hour, int minute) =>
      '${_habitPrefix(habitId)}f|$hour:$minute|$habitName';

  String _intervalPayload(
    int habitId,
    String habitName,
    int startHour,
    int startMinute,
    int endHour,
    int endMinute,
    int intervalMinutes,
  ) =>
      '${_habitPrefix(habitId)}i|$startHour:$startMinute-$endHour:$endMinute/$intervalMinutes|$habitName';

  int _intervalNotificationId(int habitId, int slot) {
    final candidate = _intervalIdBase + habitId * _maxSlotsPerDay + slot;
    // Keep within signed 32-bit integer range required by Android AlarmManager.
    if (candidate > 0x7FFFFFFF) {
      throw ArgumentError('Habit ID is too large for interval notifications.');
    }
    return candidate;
  }

  int? _extractHabitId(PendingNotificationRequest request) {
    final payload = request.payload;
    if (payload != null && payload.startsWith(_payloadPrefix)) {
      final separatorIndex = payload.indexOf('|', _payloadPrefix.length);
      if (separatorIndex > _payloadPrefix.length) {
        return int.tryParse(
          payload.substring(_payloadPrefix.length, separatorIndex),
        );
      }
    }
    return null;
  }

  bool _belongsToHabit(PendingNotificationRequest request, int habitId) {
    final payloadHabitId = _extractHabitId(request);
    if (payloadHabitId != null) {
      return payloadHabitId == habitId;
    }

    // Legacy notifications created before payload tagging.
    if (request.id == habitId) return true;
    final legacyStart = habitId * _legacyStride;
    final legacyEnd = legacyStart + _legacyStride;
    return request.payload == null &&
        request.id >= legacyStart &&
        request.id < legacyEnd;
  }

  List<_ScheduledSlot> _buildHabitSlots(Habit habit) {
    final habitId = habit.id;
    if (habitId == null || !habit.reminderEnabled) {
      return const [];
    }

    if (habit.reminderType == 'interval') {
      _validateInterval(
        startHour: habit.reminderStartHour,
        startMinute: habit.reminderStartMinute,
        endHour: habit.reminderEndHour,
        endMinute: habit.reminderEndMinute,
        intervalMinutes: habit.reminderIntervalMinutes,
      );

      final startTotal =
          habit.reminderStartHour * 60 + habit.reminderStartMinute;
      final endTotal = habit.reminderEndHour * 60 + habit.reminderEndMinute;
      final payload = _intervalPayload(
        habitId,
        habit.name,
        habit.reminderStartHour,
        habit.reminderStartMinute,
        habit.reminderEndHour,
        habit.reminderEndMinute,
        habit.reminderIntervalMinutes,
      );

      final slots = <_ScheduledSlot>[];
      int slotIndex = 0;

      for (
        int totalMinutes = startTotal;
        totalMinutes <= endTotal;
        totalMinutes += habit.reminderIntervalMinutes
      ) {
        if (slotIndex >= _maxSlotsPerDay) {
          throw ArgumentError('Too many reminders in one day.');
        }

        slots.add(
          _ScheduledSlot(
            id: _intervalNotificationId(habitId, slotIndex),
            hour: totalMinutes ~/ 60,
            minute: totalMinutes % 60,
            habitName: habit.name,
            payload: payload,
          ),
        );
        slotIndex++;
      }

      return slots;
    }

    _validateTime(habit.reminderHour, habit.reminderMinute);
    return [
      _ScheduledSlot(
        id: habitId,
        hour: habit.reminderHour,
        minute: habit.reminderMinute,
        habitName: habit.name,
        payload: _fixedPayload(
          habitId,
          habit.name,
          habit.reminderHour,
          habit.reminderMinute,
        ),
      ),
    ];
  }

  void _validateTime(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw ArgumentError('Invalid reminder time.');
    }
  }

  void _validateInterval({
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int intervalMinutes,
  }) {
    if (intervalMinutes <= 0) {
      throw ArgumentError('Interval must be greater than zero.');
    }

    _validateTime(startHour, startMinute);
    _validateTime(endHour, endMinute);

    final startTotal = startHour * 60 + startMinute;
    final endTotal = endHour * 60 + endMinute;
    if (startTotal >= endTotal) {
      throw ArgumentError('Reminder end time must be later than start time.');
    }
  }
  Future<void> _scheduleSlot(_ScheduledSlot slot) async {
  final scheduledTime = _nextInstanceOfTime(slot.hour, slot.minute);

  await _notifications.zonedSchedule(
    id: slot.id,
    title: 'Habit Reminder',
    body: 'Time to ${slot.habitName}',
    scheduledDate: scheduledTime,
    notificationDetails: _notificationDetails,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    matchDateTimeComponents: DateTimeComponents.time,
    payload: slot.payload,
  );
}
  /// Atomically replaces all notifications for [habit] using a single
  /// `pendingNotificationRequests()` lookup instead of iterating thousands of IDs.
  Future<void> replaceHabitReminder(Habit habit) async {
    if (!_isAndroidSupported || habit.id == null) return;
    await ensureInitialized();

    final desiredSlots = _buildHabitSlots(habit);

    await _enqueue(() async {
      final pending = await _notifications.pendingNotificationRequests();
      final habitId = habit.id!;
      final desiredById = {for (final slot in desiredSlots) slot.id: slot};
      final matchingPendingIds = <int>{};

      for (final request in pending) {
        if (!_belongsToHabit(request, habitId)) continue;

        final desired = desiredById[request.id];
        if (desired != null && request.payload == desired.payload) {
          matchingPendingIds.add(request.id);
        } else {
          await _notifications.cancel(id: request.id);
        }
      }

      for (final slot in desiredSlots) {
        if (!matchingPendingIds.contains(slot.id)) {
          await _scheduleSlot(slot);
        }
      }
    });
  }

  /// Reconciles all pending OS reminders with [habits] in a single diff pass.
  /// Unchanged reminders are left untouched; orphaned and legacy reminders are
  /// cancelled automatically.
  Future<void> syncReminders(List<Habit> habits) async {
    if (!_isAndroidSupported) return;
    await ensureInitialized();

    final desiredById = <int, _ScheduledSlot>{};

    for (final habit in habits) {
      if (!habit.reminderEnabled || habit.id == null) continue;
      try {
        for (final slot in _buildHabitSlots(habit)) {
          desiredById[slot.id] = slot;
        }
      } catch (e) {
        debugPrint('Reminder error for ${habit.name}: $e');
      }
    }

    await _enqueue(() async {
      final pending = await _notifications.pendingNotificationRequests();
      final validPendingIds = <int>{};

      for (final request in pending) {
        final desired = desiredById[request.id];
        if (desired != null && request.payload == desired.payload) {
          validPendingIds.add(request.id);
        } else {
          await _notifications.cancel(id: request.id);
        }
      }

      for (final slot in desiredById.values) {
        if (validPendingIds.contains(slot.id)) continue;
        try {
          await _scheduleSlot(slot);
        } catch (e) {
          debugPrint('Reminder schedule error for ${slot.habitName}: $e');
        }
      }
    });
  }

  // Fixed-time daily reminder.
  Future<void> scheduleDailyReminder({
    required int id,
    required String habitName,
    required int hour,
    required int minute,
  }) async {
    if (!_isAndroidSupported) return;
    await ensureInitialized();
    _validateTime(hour, minute);

    final slot = _ScheduledSlot(
      id: id,
      hour: hour,
      minute: minute,
      habitName: habitName,
      payload: _fixedPayload(id, habitName, hour, minute),
    );

    await _enqueue(() => _scheduleSlot(slot));
  }

  // Repeated daily reminders within a time window.
  // Uses repeating daily time-component matching so reminders do not expire
  // after 7 days and use 7x fewer OS alarms.
  Future<void> scheduleIntervalReminder({
    required int id,
    required String habitName,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required int intervalMinutes,
  }) async {
    if (!_isAndroidSupported) return;
    await ensureInitialized();

    final habit = Habit(
      id: id,
      name: habitName,
      dailyTarget: 1,
      color: '#1CB0F6',
      createdAt: '',
      reminderEnabled: true,
      reminderType: 'interval',
      reminderStartHour: startHour,
      reminderStartMinute: startMinute,
      reminderEndHour: endHour,
      reminderEndMinute: endMinute,
      reminderIntervalMinutes: intervalMinutes,
    );

    final slots = _buildHabitSlots(habit);
    await _enqueue(() async {
      for (final slot in slots) {
        await _scheduleSlot(slot);
      }
    });
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduled.isAfter(now)) {
      scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }

    return scheduled;
  }

  // Cancels only the reminders that actually belong to [id] (fixed, interval,
  // and any legacy payloadless 7-day reminders).
  Future<void> cancelReminder(int id) async {
    if (!_isAndroidSupported) return;
    await ensureInitialized();

    await _enqueue(() async {
      final pending = await _notifications.pendingNotificationRequests();
      for (final request in pending) {
        if (_belongsToHabit(request, id)) {
          await _notifications.cancel(id: request.id);
        }
      }
    });
  }

  Future<void> cancelAllReminders() async {
    if (!_isAndroidSupported) return;
    await ensureInitialized();
    await _enqueue(_notifications.cancelAll);
  }
}

class _ScheduledSlot {
  final int id;
  final int hour;
  final int minute;
  final String habitName;
  final String payload;

  const _ScheduledSlot({
    required this.id,
    required this.hour,
    required this.minute,
    required this.habitName,
    required this.payload,
  });
}
