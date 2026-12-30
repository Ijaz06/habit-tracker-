import 'package:material_ui/material_ui.dart';

import '../services/app_preferences.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../widgets/liquid_glass.dart';

class SettingsScreen extends StatefulWidget {
  final AppPreferences preferences;
  final bool embedded;
  final double bottomPadding;

  const SettingsScreen({
    super.key,
    required this.preferences,
    this.embedded = false,
    this.bottomPadding = 30,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.preferences.displayName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveDisplayName() async {
    final normalized = AppPreferences.normalizeDisplayName(_nameController.text);
    await widget.preferences.setDisplayName(normalized);

    _nameController.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );

    if (!mounted) return;
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            normalized.isEmpty
                ? 'Display name cleared. Showing default greeting.'
                : 'Greeting updated to ${AppPreferences.formatGreeting(normalized)}',
          ),
        ),
      );
  }

  Widget _sectionLabel(String label, AppPalette palette) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: palette.textSecondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final body = ListenableBuilder(
      listenable: widget.preferences,
      builder: (context, _) {
        final currentMode = widget.preferences.themeMode;
        final use24Hour = widget.preferences.use24HourFormat;

        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            20,
            widget.embedded ? 22 : 16,
            20,
            widget.bottomPadding,
          ),
          children: [
            if (widget.embedded) ...[
              Text(
                'Settings',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Profile, clock format, and appearance',
                style: TextStyle(
                  fontSize: 13,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
            ],
            _sectionLabel('PROFILE', palette),
            const SizedBox(height: 12),
            GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Display name',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Shown in your home screen greeting',
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _nameController,
                    builder: (context, value, _) {
                      final hasText = value.text.trim().isNotEmpty;
                      return TextField(
                        key: const Key('display_name_field'),
                        controller: _nameController,
                        maxLength: AppPreferences.maxDisplayNameLength,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        cursorColor: AppColors.sky,
                        style: TextStyle(color: palette.textPrimary),
                        onSubmitted: (_) => _saveDisplayName(),
                        decoration: InputDecoration(
                          hintText: 'Enter your name',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          counterText: '',
                          suffixIcon: hasText
                              ? IconButton(
                                  tooltip: 'Clear name',
                                  onPressed: _nameController.clear,
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: GlassButton(
                      key: const Key('save_name_button'),
                      height: 44,
                      onPressed: _saveDisplayName,
                      child: const Text(
                        'Save name',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            _sectionLabel('CLOCK', palette),
            const SizedBox(height: 12),
            GlassSurface(
              wrapInMaterial: true,
              child: Column(
                children: [
                  _OptionTile(
                    title: '12-hour format',
                    subtitle: 'e.g. 02:45 PM',
                    badgeText: '12h',
                    selected: !use24Hour,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.cardRadius),
                    ),
                    onTap: () => widget.preferences.setUse24HourFormat(false),
                  ),
                  const Divider(indent: 68),
                  _OptionTile(
                    title: '24-hour format',
                    subtitle: 'e.g. 14:45',
                    badgeText: '24h',
                    selected: use24Hour,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppTheme.cardRadius),
                    ),
                    onTap: () => widget.preferences.setUse24HourFormat(true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            _sectionLabel('APPEARANCE', palette),
            const SizedBox(height: 12),
            GlassSurface(
              wrapInMaterial: true,
              child: Column(
                children: [
                  _OptionTile(
                    title: 'System default',
                    subtitle: 'Follow device appearance',
                    icon: Icons.brightness_auto_rounded,
                    selected: currentMode == ThemeMode.system,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppTheme.cardRadius),
                    ),
                    onTap: () =>
                        widget.preferences.setThemeMode(ThemeMode.system),
                  ),
                  const Divider(indent: 68),
                  _OptionTile(
                    title: 'Light',
                    subtitle: 'Clean frosted appearance',
                    icon: Icons.light_mode_outlined,
                    selected: currentMode == ThemeMode.light,
                    onTap: () =>
                        widget.preferences.setThemeMode(ThemeMode.light),
                  ),
                  const Divider(indent: 68),
                  _OptionTile(
                    title: 'Dark',
                    subtitle: 'AMOLED Liquid Glass',
                    icon: Icons.dark_mode_outlined,
                    selected: currentMode == ThemeMode.dark,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppTheme.cardRadius),
                    ),
                    onTap: () =>
                        widget.preferences.setThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Preferences are saved automatically on this device.',
                style: TextStyle(
                  fontSize: 12,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(child: body),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData? icon;
  final String? badgeText;
  final bool selected;
  final BorderRadius? borderRadius;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    required this.subtitle,
    this.icon,
    this.badgeText,
    required this.selected,
    this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = selected ? AppColors.sky : palette.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.sky.withValues(
                          alpha: palette.isDark ? 0.16 : 0.12,
                        )
                      : palette.secondarySurface,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: selected
                        ? AppColors.sky.withValues(alpha: 0.35)
                        : palette.glassBorder,
                    width: 1,
                  ),
                ),
                child: Center(
                  child: badgeText != null
                      ? Text(
                          badgeText!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: foreground,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        )
                      : Icon(icon, size: 20, color: foreground),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        key: ValueKey('selected'),
                        size: 20,
                        color: AppColors.sky,
                      )
                    : const SizedBox(
                        key: ValueKey('unselected'),
                        width: 20,
                        height: 20,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
