import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../widgets/liquid_glass.dart';

class AddHabitScreen extends StatefulWidget {
  final Habit? habit;

  const AddHabitScreen({super.key, this.habit});

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController(text: '1');

  int _dailyTarget = 1;
  Color _selectedColor = AppColors.sky;
  bool _isSaving = false;

  bool _reminderEnabled = false;
  String _reminderType = 'fixed';
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);
  int _reminderIntervalMinutes = 60;
  TimeOfDay _reminderStartTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _reminderEndTime = const TimeOfDay(hour: 22, minute: 0);

  Habit? _persistedHabit;

  bool get _isEditing => widget.habit != null;

  @override
  void initState() {
    super.initState();

    final habit = widget.habit;
    if (habit != null) {
      _persistedHabit = habit;
      _nameController.text = habit.name;
      _dailyTarget = habit.dailyTarget < 1 ? 1 : habit.dailyTarget;
      _targetController.text = '$_dailyTarget';
      _selectedColor = AppColors.parseHex(habit.color);

      _reminderEnabled = habit.reminderEnabled;
      _reminderType = habit.reminderType;
      _reminderTime = TimeOfDay(
        hour: habit.reminderHour,
        minute: habit.reminderMinute,
      );
      _reminderIntervalMinutes = habit.reminderIntervalMinutes;
      _reminderStartTime = TimeOfDay(
        hour: habit.reminderStartHour,
        minute: habit.reminderStartMinute,
      );
      _reminderEndTime = TimeOfDay(
        hour: habit.reminderEndHour,
        minute: habit.reminderEndMinute,
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  String? _validateTargetText(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return 'Please enter a daily target of at least 1.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Please enter a valid whole number.';
    }
    if (parsed < 1) {
      return 'Daily target must be at least 1.';
    }
    return null;
  }

  void _setTargetValue(int value, FormFieldState<String> field) {
    final text = '$value';
    _targetController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _dailyTarget = value);
    field.didChange(text);
  }

  void _decrementTarget(FormFieldState<String> field) {
    final current = int.tryParse(_targetController.text.trim()) ?? _dailyTarget;
    if (current <= 1) return;
    _setTargetValue(current - 1, field);
  }

  void _incrementTarget(FormFieldState<String> field) {
    final current = int.tryParse(_targetController.text.trim());
    if (current == null || current < 1) {
      _setTargetValue(1, field);
      return;
    }
    final next = current + 1;
    // Guard against signed 64-bit integer wraparound without imposing a cap.
    if (next > current) {
      _setTargetValue(next, field);
    }
  }

  String _formatInterval(int minutes) {
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours == 0) {
      return '$minutes minutes';
    }

    final hourPart = '$hours hour${hours > 1 ? 's' : ''}';
    if (remainingMinutes == 0) {
      return hourPart;
    }

    return '$hourPart $remainingMinutes minutes';
  }

  Future<void> _selectTime({
    required TimeOfDay initialTime,
    required String helpText,
    required ValueChanged<TimeOfDay> onSelected,
  }) async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: helpText,
    );

    if (selectedTime != null && mounted) {
      setState(() => onSelected(selectedTime));
    }
  }

  Future<void> _saveHabit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_reminderEnabled && _reminderType == 'interval') {
      final startMinutes =
          _reminderStartTime.hour * 60 + _reminderStartTime.minute;
      final endMinutes = _reminderEndTime.hour * 60 + _reminderEndTime.minute;

      if (startMinutes >= endMinutes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('End time must be later than start time.'),
          ),
        );
        return;
      }
    }

    final parsedTarget = int.tryParse(_targetController.text.trim());
    if (parsedTarget == null || parsedTarget < 1) return;

    setState(() {
      _dailyTarget = parsedTarget;
      _isSaving = true;
    });

    final existingHabit = _persistedHabit;
    bool reminderEnabled = _reminderEnabled;
    bool savedToDatabase = false;

    try {
      if (reminderEnabled) {
        final permission =
            await NotificationService.instance.requestPermissions();
        if (!permission) {
          reminderEnabled = false;
        }
      }

      final habit = Habit(
        id: existingHabit?.id,
        name: _nameController.text.trim(),
        dailyTarget: parsedTarget,
        color:
            '#${_selectedColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
        createdAt:
            existingHabit?.createdAt ?? DateTime.now().toIso8601String(),
        reminderEnabled: reminderEnabled,
        reminderType: _reminderType,
        reminderHour: _reminderTime.hour,
        reminderMinute: _reminderTime.minute,
        reminderIntervalMinutes: _reminderIntervalMinutes,
        reminderStartHour: _reminderStartTime.hour,
        reminderStartMinute: _reminderStartTime.minute,
        reminderEndHour: _reminderEndTime.hour,
        reminderEndMinute: _reminderEndTime.minute,
      );

      final Habit savedHabit;
      if (existingHabit?.id != null) {
        await DatabaseHelper.instance.updateHabit(habit);
        savedHabit = habit;
      } else {
        final insertedId = await DatabaseHelper.instance.insertHabit(habit);
        savedHabit = habit.copyWith(id: insertedId);
      }

      _persistedHabit = savedHabit;
      savedToDatabase = true;

      // Replaces only changed/stale notifications in a single lookup.
      await NotificationService.instance.replaceHabitReminder(savedHabit);

      if (!mounted) return;

      if (_reminderEnabled && !reminderEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Habit saved, but notification permission was not granted.',
            ),
          ),
        );
      }

      Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (!mounted) return;

      final message = e.toString().toLowerCase().contains('unique')
          ? 'A habit with this name already exists.'
          : 'Could not save the habit. Please try again.';

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedToDatabase
                ? 'Habit saved, but could not schedule reminder: $e'
                : 'Could not save reminder: $e',
          ),
        ),
      );

      // Avoid leaving a newly saved habit stuck on the form where retrying
      // would trigger a duplicate-name error.
      if (savedToDatabase) {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _sectionTitle(String title, AppPalette palette) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: palette.textSecondary,
      ),
    );
  }

  Widget _timeTile({
    required AppPalette palette,
    required IconData icon,
    required String title,
    required String subtitle,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      leading: Icon(icon, color: AppColors.sky),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: palette.textSecondary),
      ),
      trailing: Text(
        time.format(context),
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: AppColors.sky,
        ),
      ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final saveFg = palette.isDark ? Colors.black : Colors.white;
    final menuBg = palette.isDark ? palette.secondarySurface : palette.surface;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit habit' : 'Create habit',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
            children: [
              Text(
                _isEditing
                    ? 'Update your routine.'
                    : 'Build a better routine.',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Customize your habit and daily goal.',
                style: TextStyle(
                  fontSize: 14,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 30),
              _sectionTitle('HABIT NAME', palette),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameController,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(color: palette.textPrimary),
                cursorColor: AppColors.sky,
                decoration: const InputDecoration(
                  hintText: 'e.g. Read 10 pages',
                  prefixIcon: Icon(Icons.edit_outlined),
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a habit name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),
              _sectionTitle('DAILY TARGET', palette),
              const SizedBox(height: 10),
              FormField<String>(
                initialValue: _targetController.text,
                validator: (_) => _validateTargetText(_targetController.text),
                builder: (field) {
                  final parsedCurrent =
                      int.tryParse(_targetController.text.trim());
                  final canDecrement =
                      parsedCurrent != null && parsedCurrent > 1;
                  final errorText = field.errorText;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassSurface(
                        borderColor: errorText != null
                            ? palette.danger
                            : palette.glassBorder,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Daily repetitions',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'How many times per day?',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: canDecrement
                                  ? () => _decrementTarget(field)
                                  : null,
                              tooltip: 'Decrease daily target',
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 54,
                                maxWidth: 108,
                              ),
                              child: IntrinsicWidth(
                                child: TextField(
                                  key: const Key('daily_target_field'),
                                  controller: _targetController,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.done,
                                  textAlign: TextAlign.center,
                                  cursorColor: AppColors.sky,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: palette.textPrimary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: palette.secondarySurface,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                        color: palette.border,
                                        width: 1,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                        color: palette.border,
                                        width: 1,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(
                                        color: AppColors.sky,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                  onChanged: (value) {
                                    final parsed = int.tryParse(value.trim());
                                    if (parsed != null && parsed >= 1) {
                                      setState(() => _dailyTarget = parsed);
                                    } else {
                                      setState(() {});
                                    }
                                    field.didChange(value);
                                  },
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => _incrementTarget(field),
                              tooltip: 'Increase daily target',
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            errorText,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.danger,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              _sectionTitle('CHOOSE A COLOUR', palette),
              const SizedBox(height: 14),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: AppColors.habitColors.map((color) {
                  final selected = color == _selectedColor;

                  return GlassPressScale(
                    pressedScale: 0.9,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 43,
                        width: 43,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: palette.textPrimary,
                                  width: 3,
                                )
                              : Border.all(
                                  color: palette.glassBorder,
                                  width: 1,
                                ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 160),
                          child: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  key: const ValueKey('checked'),
                                  color: AppColors.readableOnColor(color),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('unchecked'),
                                ),
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 30),
              _sectionTitle('REMINDERS', palette),
              const SizedBox(height: 10),
              GlassSurface(
                wrapInMaterial: true,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Enable reminder',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Get notifications for this habit',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textSecondary,
                        ),
                      ),
                      value: _reminderEnabled,
                      onChanged: (value) {
                        setState(() => _reminderEnabled = value);
                      },
                    ),
                    if (_reminderEnabled) ...[
                      const Divider(height: 24),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'REMINDER TYPE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'fixed',
                            label: Text('Fixed time'),
                            icon: Icon(Icons.alarm),
                          ),
                          ButtonSegment(
                            value: 'interval',
                            label: Text('Interval'),
                            icon: Icon(Icons.repeat),
                          ),
                        ],
                        selected: {_reminderType},
                        onSelectionChanged: (selection) {
                          setState(() {
                            _reminderType = selection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (_reminderType == 'fixed') ...[
                        _timeTile(
                          palette: palette,
                          icon: Icons.alarm_rounded,
                          title: 'Reminder time',
                          subtitle: 'Repeat every day',
                          time: _reminderTime,
                          onTap: () => _selectTime(
                            initialTime: _reminderTime,
                            helpText: 'Choose daily reminder time',
                            onSelected: (time) {
                              _reminderTime = time;
                            },
                          ),
                        ),
                      ] else ...[
                        _timeTile(
                          palette: palette,
                          icon: Icons.wb_sunny_outlined,
                          title: 'Start time',
                          subtitle: 'When reminders begin',
                          time: _reminderStartTime,
                          onTap: () => _selectTime(
                            initialTime: _reminderStartTime,
                            helpText: 'Choose reminder start time',
                            onSelected: (time) {
                              _reminderStartTime = time;
                            },
                          ),
                        ),
                        _timeTile(
                          palette: palette,
                          icon: Icons.nightlight_outlined,
                          title: 'End time',
                          subtitle: 'When reminders stop',
                          time: _reminderEndTime,
                          onTap: () => _selectTime(
                            initialTime: _reminderEndTime,
                            helpText: 'Choose reminder end time',
                            onSelected: (time) {
                              _reminderEndTime = time;
                            },
                          ),
                        ),
                        const Divider(height: 24),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'REMIND ME EVERY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<int>(
                          initialValue: _reminderIntervalMinutes,
                          isExpanded: true,
                          dropdownColor: menuBg,
                          iconEnabledColor: palette.textSecondary,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 15,
                          ),
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.timer_outlined),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 15,
                              child: Text('15 minutes'),
                            ),
                            DropdownMenuItem(
                              value: 30,
                              child: Text('30 minutes'),
                            ),
                            DropdownMenuItem(
                              value: 60,
                              child: Text('1 hour'),
                            ),
                            DropdownMenuItem(
                              value: 90,
                              child: Text('1 hour 30 minutes'),
                            ),
                            DropdownMenuItem(
                              value: 120,
                              child: Text('2 hours'),
                            ),
                            DropdownMenuItem(
                              value: 180,
                              child: Text('3 hours'),
                            ),
                            DropdownMenuItem(
                              value: 240,
                              child: Text('4 hours'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _reminderIntervalMinutes = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.secondarySurface,
                            borderRadius: BorderRadius.circular(
                              AppTheme.controlRadius,
                            ),
                            border: Border.all(
                              color: palette.border,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'You will receive a reminder every '
                            '${_formatInterval(_reminderIntervalMinutes)} '
                            'between ${_reminderStartTime.format(context)} '
                            'and ${_reminderEndTime.format(context)}.',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                child: GlassButton(
                  height: 54,
                  onPressed: _isSaving ? null : _saveHabit,
                  child: _isSaving
                      ? SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: saveFg,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Update habit' : 'Save habit',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
