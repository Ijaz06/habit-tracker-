import 'package:material_ui/material_ui.dart';

class AppColors {
  // Habit accent palette (preserved across light and dark modes).
  static const Color sky = Color(0xFF1CB0F6);
  static const Color leaf = Color(0xFF58CC02);
  static const Color sun = Color(0xFFFFC800);
  static const Color rose = Color(0xFFFF86D0);
  static const Color violet = Color(0xFF7A5CFF);
  static const Color orange = Color(0xFFFF8A3D);
  static const Color teal = Color(0xFF00A3A3);
  static const Color slate = Color(0xFF5B6B7B);

  static const List<Color> habitColors = [
    sky,
    leaf,
    sun,
    rose,
    violet,
    orange,
    teal,
    slate,
  ];

  // Light theme palette (frosted porcelain glass over soft neutral canvas).
  static const Color background = Color(0xFFF3F5F9);
  static const Color surface = Colors.white;
  static const Color secondarySurface = Color(0xFFEBEEF4);
  static const Color textPrimary = Color(0xFF181B26);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textDisabled = Color(0xFFADB5C2);
  static const Color border = Color(0x140F172A);
  static const Color danger = Color(0xFFDC2626);
  static const Color heroProgressTrack = Color(0xFF3E4352);

  static const Color lightGlassSurface = Color(0xECFFFFFF);
  static const Color lightGlassFloatingSurface = Color(0xCCF8FAFC);
  static const Color lightGlassBorder = Color(0x1A0F172A);
  static const Color lightGlassHighlight = Color(0xCCFFFFFF);
  static const Color lightGlassSheen = Color(0x52FFFFFF);

  // AMOLED dark theme palette (true black + translucent charcoal Liquid Glass).
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF111111);
  static const Color darkSecondarySurface = Color(0xFF151515);
  static const Color darkBorder = Color(0x1FFFFFFF);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFA1A1AA);
  static const Color darkTextDisabled = Color(0xFF666666);
  static const Color darkDanger = Color(0xFFEF4444);

  static const Color darkGlassSurface = Color(0xD9111113);
  static const Color darkGlassFloatingSurface = Color(0xBA121214);
  static const Color darkGlassBorder = Color(0x1FFFFFFF);
  static const Color darkGlassHighlight = Color(0x2BFFFFFF);
  static const Color darkGlassSheen = Color(0x12FFFFFF);

  // Heatmap progression ramps (5 steps: empty -> highest completion).
  static const List<Color> lightHeatmapColors = [
    Color(0xFFE9EDF3),
    Color(0xFFD7F0FF),
    Color(0xFF9BD8FA),
    Color(0xFF55B9F0),
    Color(0xFF168BD0),
  ];

  static const List<Color> darkHeatmapColors = [
    darkSecondarySurface,
    Color(0xFF0D4766),
    Color(0xFF116A99),
    Color(0xFF168BD0),
    sky,
  ];

  static Color parseHex(String hex) {
    final cleaned = hex.trim().replaceFirst('#', '');
    final normalized = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    if (normalized.length != 8) return sky;
    final value = int.tryParse(normalized, radix: 16);
    return value != null ? Color(value) : sky;
  }

  /// Returns a high-contrast foreground color for icons/text placed on [color].
  static Color readableOnColor(Color color) {
    return color.computeLuminance() > 0.5
        ? const Color(0xFF111111)
        : Colors.white;
  }
}
