import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final bool isDark;
  final Color background;
  final Color surface;
  final Color secondarySurface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color danger;
  final Color glassSurface;
  final Color glassFloatingSurface;
  final Color glassBorder;
  final Color glassHighlight;
  final Color glassSheen;
  final Color heroBackground;
  final Color heroBorder;
  final Color heroTextPrimary;
  final Color heroTextSecondary;
  final Color heroProgressTrack;
  final List<Color> heatmapColors;
  final Color heatmapFutureColor;

  const AppPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.secondarySurface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.danger,
    required this.glassSurface,
    required this.glassFloatingSurface,
    required this.glassBorder,
    required this.glassHighlight,
    required this.glassSheen,
    required this.heroBackground,
    required this.heroBorder,
    required this.heroTextPrimary,
    required this.heroTextSecondary,
    required this.heroProgressTrack,
    required this.heatmapColors,
    required this.heatmapFutureColor,
  });

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? secondarySurface,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? danger,
    Color? glassSurface,
    Color? glassFloatingSurface,
    Color? glassBorder,
    Color? glassHighlight,
    Color? glassSheen,
    Color? heroBackground,
    Color? heroBorder,
    Color? heroTextPrimary,
    Color? heroTextSecondary,
    Color? heroProgressTrack,
    List<Color>? heatmapColors,
    Color? heatmapFutureColor,
  }) {
    return AppPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      danger: danger ?? this.danger,
      glassSurface: glassSurface ?? this.glassSurface,
      glassFloatingSurface: glassFloatingSurface ?? this.glassFloatingSurface,
      glassBorder: glassBorder ?? this.glassBorder,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      glassSheen: glassSheen ?? this.glassSheen,
      heroBackground: heroBackground ?? this.heroBackground,
      heroBorder: heroBorder ?? this.heroBorder,
      heroTextPrimary: heroTextPrimary ?? this.heroTextPrimary,
      heroTextSecondary: heroTextSecondary ?? this.heroTextSecondary,
      heroProgressTrack: heroProgressTrack ?? this.heroProgressTrack,
      heatmapColors: heatmapColors ?? this.heatmapColors,
      heatmapFutureColor: heatmapFutureColor ?? this.heatmapFutureColor,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;

    final lerpedHeatmap = List<Color>.generate(
      heatmapColors.length,
      (i) => Color.lerp(heatmapColors[i], other.heatmapColors[i], t)!,
      growable: false,
    );

    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      secondarySurface:
          Color.lerp(secondarySurface, other.secondarySurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      glassFloatingSurface:
          Color.lerp(glassFloatingSurface, other.glassFloatingSurface, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      glassHighlight: Color.lerp(glassHighlight, other.glassHighlight, t)!,
      glassSheen: Color.lerp(glassSheen, other.glassSheen, t)!,
      heroBackground: Color.lerp(heroBackground, other.heroBackground, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      heroTextPrimary: Color.lerp(heroTextPrimary, other.heroTextPrimary, t)!,
      heroTextSecondary:
          Color.lerp(heroTextSecondary, other.heroTextSecondary, t)!,
      heroProgressTrack:
          Color.lerp(heroProgressTrack, other.heroProgressTrack, t)!,
      heatmapColors: lerpedHeatmap,
      heatmapFutureColor:
          Color.lerp(heatmapFutureColor, other.heatmapFutureColor, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette {
    final theme = Theme.of(this);
    return theme.extension<AppPalette>() ??
        (theme.brightness == Brightness.dark
            ? AppTheme.darkPalette
            : AppTheme.lightPalette);
  }
}

class AppTheme {
  static const double cardRadius = 18;
  static const double heroCardRadius = 20;
  static const double controlRadius = 14;
  static const double navRadius = 32;

  static final AppPalette lightPalette = AppPalette(
    isDark: false,
    background: AppColors.background,
    surface: AppColors.surface,
    secondarySurface: AppColors.secondarySurface,
    border: AppColors.border,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textDisabled: AppColors.textDisabled,
    danger: AppColors.danger,
    glassSurface: AppColors.lightGlassSurface,
    glassFloatingSurface: AppColors.lightGlassFloatingSurface,
    glassBorder: AppColors.lightGlassBorder,
    glassHighlight: AppColors.lightGlassHighlight,
    glassSheen: AppColors.lightGlassSheen,
    heroBackground: const Color(0xEA181C28),
    heroBorder: const Color(0x28FFFFFF),
    heroTextPrimary: Colors.white,
    heroTextSecondary: Colors.white70,
    heroProgressTrack: AppColors.heroProgressTrack,
    heatmapColors: AppColors.lightHeatmapColors,
    heatmapFutureColor: const Color(0xFFE9EDF3).withValues(alpha: 0.45),
  );

  static final AppPalette darkPalette = AppPalette(
    isDark: true,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    secondarySurface: AppColors.darkSecondarySurface,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textDisabled: AppColors.darkTextDisabled,
    danger: AppColors.darkDanger,
    glassSurface: AppColors.darkGlassSurface,
    glassFloatingSurface: AppColors.darkGlassFloatingSurface,
    glassBorder: AppColors.darkGlassBorder,
    glassHighlight: AppColors.darkGlassHighlight,
    glassSheen: AppColors.darkGlassSheen,
    heroBackground: AppColors.darkGlassSurface,
    heroBorder: AppColors.darkGlassBorder,
    heroTextPrimary: AppColors.darkTextPrimary,
    heroTextSecondary: AppColors.darkTextSecondary,
    heroProgressTrack: const Color(0x24FFFFFF),
    heatmapColors: AppColors.darkHeatmapColors,
    heatmapFutureColor: AppColors.darkSecondarySurface.withValues(alpha: 0.42),
  );

  static final ThemeData lightTheme = _buildTheme(lightPalette);
  static final ThemeData darkTheme = _buildTheme(darkPalette);

  static SystemUiOverlayStyle systemOverlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          isDark ? AppColors.darkBackground : AppColors.background,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData _buildTheme(AppPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final menuSurface = p.isDark ? p.secondarySurface : p.surface;
    final inputFill = p.isDark ? p.secondarySurface : p.secondarySurface;
    final primaryButtonBg = p.isDark ? Colors.white : AppColors.textPrimary;
    final primaryButtonFg = p.isDark ? Colors.black : Colors.white;
    final selectedTint = AppColors.sky.withValues(alpha: p.isDark ? 0.18 : 0.14);
    final overlayStyle = systemOverlayStyleFor(brightness);
    final solidBorder = p.isDark ? const Color(0xFF262626) : p.border;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.sky,
      onPrimary: AppColors.readableOnColor(AppColors.sky),
      primaryContainer: selectedTint,
      onPrimaryContainer: p.isDark ? Colors.white : AppColors.textPrimary,
      secondary: p.textPrimary,
      onSecondary: p.background,
      secondaryContainer: p.secondarySurface,
      onSecondaryContainer: p.textPrimary,
      tertiary: AppColors.leaf,
      onTertiary: AppColors.readableOnColor(AppColors.leaf),
      error: p.danger,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.secondarySurface,
      surfaceContainerHighest: p.isDark ? solidBorder : p.secondarySurface,
      outline: p.glassBorder,
      outlineVariant: p.glassBorder,
      shadow: Colors.transparent,
      scrim: Colors.black.withValues(alpha: p.isDark ? 0.68 : 0.42),
      inverseSurface: p.textPrimary,
      onInverseSurface: p.background,
      inversePrimary: AppColors.sky,
    );

    final baseTextTheme = ThemeData(
      brightness: brightness,
      fontFamily: 'Roboto',
    ).textTheme.apply(
          bodyColor: p.textPrimary,
          displayColor: p.textPrimary,
          fontFamily: 'Roboto',
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: p.background,
      canvasColor: menuSurface,
      cardColor: p.surface,
      dividerColor: p.glassBorder,
      disabledColor: p.textDisabled,
      colorScheme: colorScheme,
      textTheme: baseTextTheme,
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle,
        iconTheme: IconThemeData(color: p.textPrimary),
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(
        color: p.glassBorder,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: TextStyle(color: p.textSecondary),
        labelStyle: TextStyle(color: p.textSecondary),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.glassBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.glassBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: const BorderSide(color: AppColors.sky, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: p.danger, width: 1.4),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryButtonBg,
        foregroundColor: primaryButtonFg,
        elevation: p.isDark ? 0 : 2,
        focusElevation: p.isDark ? 0 : 2,
        hoverElevation: p.isDark ? 0 : 3,
        highlightElevation: p.isDark ? 0 : 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: p.isDark ? const Color(0x33FFFFFF) : Colors.transparent,
            width: 1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryButtonBg,
          foregroundColor: primaryButtonFg,
          disabledBackgroundColor: p.secondarySurface,
          disabledForegroundColor: p.textDisabled,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.sky,
          disabledForegroundColor: p.textDisabled,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          disabledForegroundColor: p.textDisabled,
          side: BorderSide(color: p.glassBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.textPrimary,
          disabledForegroundColor: p.textDisabled,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 14,
          height: 1.45,
          color: p.textSecondary,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: menuSurface,
        surfaceTintColor: Colors.transparent,
        elevation: p.isDark ? 0 : 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
        textStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: p.textPrimary,
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(menuSurface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: WidgetStatePropertyAll(p.isDark ? 0 : 3),
          side: WidgetStatePropertyAll(
            BorderSide(color: p.glassBorder, width: 1),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(menuSurface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: WidgetStatePropertyAll(p.isDark ? 0 : 3),
          side: WidgetStatePropertyAll(
            BorderSide(color: p.glassBorder, width: 1),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
          ),
        ),
        textStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 14,
          color: p.textPrimary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isDark ? p.secondarySurface : AppColors.textPrimary,
        contentTextStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: p.isDark ? 0 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
        subtitleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          color: p.textSecondary,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return p.textDisabled;
          if (states.contains(WidgetState.selected)) return AppColors.sky;
          return p.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.sky.withValues(alpha: p.isDark ? 0.28 : 0.22);
          }
          return p.secondarySurface;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.sky.withValues(alpha: 0.45);
          }
          return p.glassBorder;
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return p.isDark ? const Color(0xFF232327) : selectedTint;
            }
            return p.secondarySurface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textDisabled;
            if (states.contains(WidgetState.selected)) return p.textPrimary;
            return p.textSecondary;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textDisabled;
            if (states.contains(WidgetState.selected)) return p.textPrimary;
            return p.textSecondary;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: p.glassBorder, width: 1),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
          ),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
        dialBackgroundColor: p.secondarySurface,
        dialHandColor: AppColors.sky,
        dialTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.readableOnColor(AppColors.sky);
          }
          return p.textPrimary;
        }),
        hourMinuteColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return selectedTint;
          return p.secondarySurface;
        }),
        hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.sky;
          return p.textPrimary;
        }),
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
        dayPeriodColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return selectedTint;
          return p.secondarySurface;
        }),
        dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.sky;
          return p.textPrimary;
        }),
        dayPeriodBorderSide: BorderSide(color: p.glassBorder, width: 1),
        dayPeriodShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
        entryModeIconColor: p.textSecondary,
        timeSelectorSeparatorColor: WidgetStatePropertyAll(p.textSecondary),
        helpTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: p.textSecondary,
        ),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: p.textSecondary,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColors.sky,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: p.glassBorder, width: 1),
        ),
        headerBackgroundColor: p.surface,
        headerForegroundColor: p.textPrimary,
        dividerColor: p.glassBorder,
        weekdayStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.textSecondary,
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return p.textDisabled;
          if (states.contains(WidgetState.selected)) {
            return AppColors.readableOnColor(AppColors.sky);
          }
          return p.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.sky;
          return Colors.transparent;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.readableOnColor(AppColors.sky);
          }
          return AppColors.sky;
        }),
        todayBorder: const BorderSide(color: AppColors.sky, width: 1),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return p.textDisabled;
          if (states.contains(WidgetState.selected)) {
            return AppColors.readableOnColor(AppColors.sky);
          }
          return p.textPrimary;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.sky;
          return Colors.transparent;
        }),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: p.textSecondary,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColors.sky,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.isDark ? p.secondarySurface : AppColors.textPrimary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.glassBorder, width: 1),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          color: Colors.white,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.sky,
        linearTrackColor: p.heroProgressTrack,
        circularTrackColor: p.secondarySurface,
      ),
    );
  }
}
