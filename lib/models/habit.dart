
class Habit {
  final int? id;
  final String name;
  final int dailyTarget;
  final String color;
  final String createdAt;

  final bool reminderEnabled;

  // fixed or interval
  final String reminderType;

  // Fixed-time reminder
  final int reminderHour;
  final int reminderMinute;

  // Interval reminder
  final int reminderIntervalMinutes;
  final int reminderStartHour;
  final int reminderStartMinute;
  final int reminderEndHour;
  final int reminderEndMinute;

  const Habit({
    this.id,
    required this.name,
    required this.dailyTarget,
    required this.color,
    required this.createdAt,
    this.reminderEnabled = false,
    this.reminderType = 'fixed',
    this.reminderHour = 9,
    this.reminderMinute = 0,
    this.reminderIntervalMinutes = 60,
    this.reminderStartHour = 8,
    this.reminderStartMinute = 0,
    this.reminderEndHour = 22,
    this.reminderEndMinute = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'daily_target': dailyTarget,
      'color': color,
      'created_at': createdAt,
      'reminder_enabled': reminderEnabled ? 1 : 0,
      'reminder_type': reminderType,
      'reminder_hour': reminderHour,
      'reminder_minute': reminderMinute,
      'reminder_interval_minutes': reminderIntervalMinutes,
      'reminder_start_hour': reminderStartHour,
      'reminder_start_minute': reminderStartMinute,
      'reminder_end_hour': reminderEndHour,
      'reminder_end_minute': reminderEndMinute,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as int?,
      name: map['name'] as String,
      dailyTarget: map['daily_target'] as int,
      color: map['color'] as String,
      createdAt: map['created_at'] as String,
      reminderEnabled: (map['reminder_enabled'] as int? ?? 0) == 1,
      reminderType: map['reminder_type'] as String? ?? 'fixed',
      reminderHour: map['reminder_hour'] as int? ?? 9,
      reminderMinute: map['reminder_minute'] as int? ?? 0,
      reminderIntervalMinutes:
          map['reminder_interval_minutes'] as int? ?? 60,
      reminderStartHour: map['reminder_start_hour'] as int? ?? 8,
      reminderStartMinute: map['reminder_start_minute'] as int? ?? 0,
      reminderEndHour: map['reminder_end_hour'] as int? ?? 22,
      reminderEndMinute: map['reminder_end_minute'] as int? ?? 0,
    );
  }

  Habit copyWith({
    int? id,
    String? name,
    int? dailyTarget,
    String? color,
    String? createdAt,
    bool? reminderEnabled,
    String? reminderType,
    int? reminderHour,
    int? reminderMinute,
    int? reminderIntervalMinutes,
    int? reminderStartHour,
    int? reminderStartMinute,
    int? reminderEndHour,
    int? reminderEndMinute,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderType: reminderType ?? this.reminderType,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      reminderIntervalMinutes:
          reminderIntervalMinutes ?? this.reminderIntervalMinutes,
      reminderStartHour: reminderStartHour ?? this.reminderStartHour,
      reminderStartMinute:
          reminderStartMinute ?? this.reminderStartMinute,
      reminderEndHour: reminderEndHour ?? this.reminderEndHour,
      reminderEndMinute: reminderEndMinute ?? this.reminderEndMinute,
    );
  }
}
