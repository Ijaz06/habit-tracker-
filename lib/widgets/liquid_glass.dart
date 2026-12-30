import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/app_colors.dart';
import '../utils/app_theme.dart';

final Map<int, LinearGradient> _reflectionGradientCache = {};

LinearGradient _cachedReflectionGradient(Color highlight) {
  return _reflectionGradientCache.putIfAbsent(
    highlight.toARGB32(),
    () => LinearGradient(
      colors: [
        Colors.transparent,
        highlight,
        Colors.transparent,
      ],
      stops: const [0.0, 0.5, 1.0],
    ),
  );
}

/// Reusable Liquid Glass surface with restrained specular reflection,
/// hairline translucent border, and opt-in BackdropFilter blur.
///
/// Leave [enableBlur] as `false` inside scrolling lists so mid-range Android
/// devices avoid stacking multiple Gaussian blur passes per frame.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool enableBlur;
  final double blurSigma;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final bool showTopReflection;
  final bool wrapInMaterial;
  final Gradient? surfaceGradient;
  final List<BoxShadow>? boxShadow;

  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = AppTheme.cardRadius,
    this.enableBlur = false,
    this.blurSigma = 12,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.showTopReflection = true,
    this.wrapInMaterial = false,
    this.surfaceGradient,
    this.boxShadow,
  });

  static const List<BoxShadow> _lightCardShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(borderRadius);
    final useBlur = enableBlur && !kIsWeb && blurSigma > 0;

    final surfaceColor = color ??
        (useBlur ? palette.glassFloatingSurface : palette.glassSurface);
    final resolvedBorder = borderColor ?? palette.glassBorder;

    Widget content =
        padding != null ? Padding(padding: padding!, child: child) : child;

    if (wrapInMaterial) {
      content = Material(
        type: MaterialType.transparency,
        child: content,
      );
    }

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: surfaceGradient == null ? surfaceColor : null,
        gradient: surfaceGradient,
        borderRadius: radius,
        border: Border.all(
          color: resolvedBorder,
          width: borderWidth,
        ),
        boxShadow: boxShadow ?? (palette.isDark ? null : _lightCardShadow),
      ),
      child: showTopReflection
          ? Stack(
              fit: StackFit.passthrough,
              children: [
                content,
                Positioned(
                  top: 0,
                  left: borderRadius * 0.65,
                  right: borderRadius * 0.65,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: _cachedReflectionGradient(
                          palette.glassHighlight,
                        ),
                      ),
                      child: const SizedBox(height: 1),
                    ),
                  ),
                ),
              ],
            )
          : content,
    );

    if (useBlur) {
      surface = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurSigma,
            sigmaY: blurSigma,
          ),
          child: surface,
        ),
      );
    }

    if (margin != null) {
      surface = Padding(
        padding: margin!,
        child: surface,
      );
    }

    return surface;
  }
}

/// Tactile press micro-interaction for buttons and glass controls.
class GlassPressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double pressedScale;
  final Duration duration;

  const GlassPressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.965,
    this.duration = const Duration(milliseconds: 110),
  });

  @override
  State<GlassPressScale> createState() => _GlassPressScaleState();
}

class _GlassPressScaleState extends State<GlassPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && widget.enabled ? widget.pressedScale : 1.0,
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Refined Liquid Glass action button with tactile press feedback.
class GlassButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final bool prominent;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const GlassButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.prominent = true,
    this.height = 52,
    this.borderRadius = AppTheme.controlRadius,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null;

    final Color bg;
    final Color fg;
    final Color border;

    if (!enabled) {
      bg = palette.secondarySurface;
      fg = palette.textDisabled;
      border = palette.glassBorder;
    } else if (prominent) {
      bg = palette.isDark ? Colors.white : AppColors.textPrimary;
      fg = palette.isDark ? Colors.black : Colors.white;
      border = palette.isDark ? const Color(0x40FFFFFF) : AppColors.textPrimary;
    } else {
      bg = palette.glassSurface;
      fg = palette.textPrimary;
      border = palette.glassBorder;
    }

    return GlassPressScale(
      enabled: enabled,
      child: SizedBox(
        height: height,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            side: BorderSide(color: border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: padding,
              child: Center(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: fg,
                      size: 19,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Navigation item definition.
class GlassNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const GlassNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

/// Floating Liquid Glass expanding-capsule navigation bar.
///
/// The active destination expands smoothly into a concentric tinted capsule
/// displaying its filled icon and label side-by-side, while inactive
/// destinations remain compact icon-only touch targets.
class GlassNavigationBar extends StatefulWidget {
  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const GlassNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const double barHeight = 64;
  static const double _topMargin = 6;
  static const double _bottomGap = 14;
  static const double _horizontalMargin = 24;
  static const double _barPadding = 6;
  static const double _activeWeight = 2.0;
  static const double _inactiveWeight = 1.0;

  static const BoxShadow _darkShadow = BoxShadow(
    color: Color(0x73000000),
    blurRadius: 22,
    offset: Offset(0, 8),
  );

  static const BoxShadow _lightShadow = BoxShadow(
    color: Color(0x160F172A),
    blurRadius: 22,
    offset: Offset(0, 8),
  );

  static const LinearGradient _darkOuterGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xD41C1C20),
      Color(0xC7111114),
    ],
  );

  static const LinearGradient _lightOuterGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xDCFFFFFF),
      Color(0xCCF3F6FA),
    ],
  );

  static const LinearGradient _darkPillGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x381CB0F6),
      Color(0x221CB0F6),
    ],
  );

  static const LinearGradient _lightPillGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x301CB0F6),
      Color(0x1F1CB0F6),
    ],
  );

  static double bottomMarginFor(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return bottomInset > 0 ? bottomInset + 8 : _bottomGap;
  }

  static double totalClearanceFor(BuildContext context) {
    return barHeight + _topMargin + bottomMarginFor(context) + 12;
  }

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<GlassNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late List<double> _fromWeights;
  late List<double> _toWeights;

  List<double> _weightsFor(int count, int selectedIndex) {
    return List<double>.generate(
      count,
      (i) => i == selectedIndex
          ? GlassNavigationBar._activeWeight
          : GlassNavigationBar._inactiveWeight,
      growable: false,
    );
  }

  List<double> _currentWeights(double t) {
    final count = widget.items.length;
    if (_fromWeights.length != count || _toWeights.length != count) {
      return _weightsFor(count, widget.selectedIndex);
    }

    return List<double>.generate(
      count,
      (i) => _fromWeights[i] + (_toWeights[i] - _fromWeights[i]) * t,
      growable: false,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1.0,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _fromWeights = _weightsFor(widget.items.length, widget.selectedIndex);
    _toWeights = _weightsFor(widget.items.length, widget.selectedIndex);
  }

  @override
  void didUpdateWidget(covariant GlassNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.items.length != widget.items.length) {
      _fromWeights = _currentWeights(_curve.value);
      _toWeights = _weightsFor(widget.items.length, widget.selectedIndex);
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (index == widget.selectedIndex) return;
    HapticFeedback.selectionClick();
    widget.onSelected(index);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = palette.isDark;
    final bottomMargin = GlassNavigationBar.bottomMarginFor(context);

    const barHeight = GlassNavigationBar.barHeight;
    const barPadding = GlassNavigationBar._barPadding;
    const outerRadius = barHeight / 2;
    const innerHeight = barHeight - (barPadding * 2);
    const innerRadius = innerHeight / 2;
    const outerBorderRadius = BorderRadius.all(Radius.circular(outerRadius));
    const innerBorderRadius = BorderRadius.all(Radius.circular(innerRadius));

    final outerBorderColor =
        isDark ? const Color(0x2EFFFFFF) : const Color(0xE6FFFFFF);
    final innerBorderColor =
        isDark ? const Color(0x471CB0F6) : const Color(0x331CB0F6);
    final activeFg = isDark ? Colors.white : AppColors.textPrimary;
    final inactiveFg =
        isDark ? const Color(0xFFA1A1AA) : const Color(0xFF5F6775);
    final reflectionColor =
        isDark ? const Color(0x38FFFFFF) : const Color(0xB3FFFFFF);

    Widget glassCapsule = DecoratedBox(
      decoration: BoxDecoration(
        gradient: isDark
            ? GlassNavigationBar._darkOuterGradient
            : GlassNavigationBar._lightOuterGradient,
        borderRadius: outerBorderRadius,
        border: Border.all(
          color: outerBorderColor,
          width: 1.15,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: outerRadius * 0.85,
            right: outerRadius * 0.85,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: _cachedReflectionGradient(reflectionColor),
                ),
                child: const SizedBox(height: 1),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(barPadding),
            child: SizedBox(
              height: innerHeight,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final totalWidth = constraints.maxWidth;
                  final count = widget.items.length;

                  return AnimatedBuilder(
                    animation: _curve,
                    builder: (context, _) {
                      final t = _curve.value;
                      final weights = _currentWeights(t);
                      double weightSum = 0;
                      for (final w in weights) {
                        weightSum += w;
                      }

                      final widths = List<double>.filled(count, 0);
                      final lefts = List<double>.filled(count, 0);
                      double cursor = 0;
                      for (int i = 0; i < count; i++) {
                        final w = totalWidth * (weights[i] / weightSum);
                        lefts[i] = cursor;
                        widths[i] = w;
                        cursor += w;
                      }

                      // Interpolate the single gliding inner capsule rect so it
                      // smoothly slides and stretches between tabs.
                      final selectedIdx =
                          widget.selectedIndex.clamp(0, count - 1);
                      final pillLeft = lefts[selectedIdx];
                      final pillWidth = widths[selectedIdx];

                      return Stack(
                        children: [
                          Positioned(
                            left: pillLeft,
                            top: 0,
                            bottom: 0,
                            width: pillWidth,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: isDark
                                      ? GlassNavigationBar._darkPillGradient
                                      : GlassNavigationBar._lightPillGradient,
                                  borderRadius: innerBorderRadius,
                                  border: Border.all(
                                    color: innerBorderColor,
                                    width: 0.9,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          for (int i = 0; i < count; i++)
                            _buildNavTab(
                              index: i,
                              left: lefts[i],
                              width: widths[i],
                              weight: weights[i],
                              selected: i == selectedIdx,
                              activeFg: activeFg,
                              inactiveFg: inactiveFg,
                              innerBorderRadius: innerBorderRadius,
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );

    if (!kIsWeb) {
      glassCapsule = ClipRRect(
        borderRadius: outerBorderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: glassCapsule,
        ),
      );
    }

    return RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          GlassNavigationBar._horizontalMargin,
          GlassNavigationBar._topMargin,
          GlassNavigationBar._horizontalMargin,
          bottomMargin,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: outerBorderRadius,
                boxShadow: [
                  isDark
                      ? GlassNavigationBar._darkShadow
                      : GlassNavigationBar._lightShadow,
                ],
              ),
              child: glassCapsule,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavTab({
    required int index,
    required double left,
    required double width,
    required double weight,
    required bool selected,
    required Color activeFg,
    required Color inactiveFg,
    required BorderRadius innerBorderRadius,
  }) {
    final item = widget.items[index];
    final expansion = ((weight - GlassNavigationBar._inactiveWeight) /
            (GlassNavigationBar._activeWeight -
                GlassNavigationBar._inactiveWeight))
        .clamp(0.0, 1.0);
    final fg = Color.lerp(inactiveFg, activeFg, expansion)!;
    final showLabel = expansion > 0.08;

    return Positioned(
      left: left,
      top: 0,
      bottom: 0,
      width: width,
      child: Tooltip(
        message: item.label,
        child: Semantics(
          selected: selected,
          button: true,
          label: item.label,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: innerBorderRadius,
              onTap: () => _handleTap(index),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 22,
                        color: fg,
                      ),
                      if (showLabel)
                        Flexible(
                          child: ClipRect(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: expansion,
                              child: Opacity(
                                opacity: expansion,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 7),
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.clip,
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.1,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Presents a floating Liquid Glass dialog with dimmed backdrop and a
/// subtle scale/fade entrance transition.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required String title,
  required String message,
  required List<Widget> actions,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final barrierColor = Colors.black.withValues(
    alpha: isDark ? 0.68 : 0.42,
  );

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: barrierColor,
    transitionDuration: const Duration(milliseconds: 210),
    pageBuilder: (dialogContext, _, _) {
      final palette = dialogContext.palette;

      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: GlassSurface(
              enableBlur: true,
              blurSigma: 12,
              borderRadius: AppTheme.heroCardRadius,
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
              wrapInMaterial: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.48,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Smooth, understated fade + upward slide route transition for pushed screens.
class GlassPageRoute<T> extends PageRouteBuilder<T> {
  GlassPageRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 240),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.035),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
