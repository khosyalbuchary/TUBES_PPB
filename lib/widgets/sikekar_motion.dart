import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// Haptic feedback aman lintas platform: hanya dipanggil saat bukan Web (`!kIsWeb`).
void triggerLightHaptic() {
  if (!kIsWeb) {
    HapticFeedback.lightImpact();
  }
}

void triggerSelectionHaptic() {
  if (!kIsWeb) {
    HapticFeedback.selectionClick();
  }
}

enum TactileButtonVariant {
  primary,
  secondary,
  ghost,
  invertedWhite,
}

/// Tombol presisi Quiet-Luxury: hover lift -1.5px, spring press 0.97,
/// panah geser halus saat hover, diffused cypress shadow, dan morphing ke loading.
class TactileButton extends StatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = TactileButtonVariant.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.isLoading = false,
    this.isDestructive = false,
    this.fullWidth = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final TactileButtonVariant variant;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool isDestructive;
  final bool fullWidth;
  final bool compact;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color? solidBg;
    Gradient? bgGradient;
    Color fgColor;
    Border? border;
    List<BoxShadow>? shadows;

    switch (widget.variant) {
      case TactileButtonVariant.primary:
        if (!_enabled) {
          solidBg = colors.elevatedWell;
          fgColor = colors.inkMuted;
        } else if (widget.isDestructive) {
          solidBg = colors.alertText;
          fgColor = Colors.white;
        } else {
          bgGradient = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [colors.brandSecondary, colors.brandPrimary]
                : [colors.brandPrimary, colors.brandSecondary],
          );
          fgColor = isDark ? const Color(0xFF0A0F0E) : Colors.white;
          shadows = [
            BoxShadow(
              color: colors.brandPrimary.withValues(alpha: _hovered ? 0.30 : 0.22),
              blurRadius: _hovered ? 20 : 14,
              offset: const Offset(0, 6),
            ),
          ];
        }
      case TactileButtonVariant.invertedWhite:
        solidBg = _hovered ? const Color(0xFFF6F7F5) : Colors.white;
        fgColor = const Color(0xFF0D3B35);
        shadows = [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ];
      case TactileButtonVariant.secondary:
        solidBg = _hovered ? colors.elevatedWell : colors.surface;
        fgColor = widget.isDestructive ? colors.alertText : colors.inkPrimary;
        border = Border.all(
          color: widget.isDestructive
              ? colors.alertText.withValues(alpha: _hovered ? 0.45 : 0.22)
              : colors.surfaceRim,
          width: 0.9,
        );
        shadows = [
          BoxShadow(
            color: colors.contactShadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ];
      case TactileButtonVariant.ghost:
        solidBg = !_hovered
            ? Colors.transparent
            : (widget.isDestructive
                ? colors.alertBg
                : colors.brandPrimary.withValues(alpha: 0.08));
        fgColor = widget.isDestructive ? colors.alertText : colors.brandPrimary;
    }

    final translateY = !_enabled
        ? 0.0
        : (_pressed ? 0.5 : (_hovered ? -1.5 : 0.0));

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (_enabled) setState(() => _hovered = true);
      },
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _enabled
            ? () {
                triggerLightHaptic();
                widget.onPressed?.call();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, translateY, 0),
            width: widget.fullWidth ? double.infinity : null,
            constraints: BoxConstraints(
              minHeight: widget.compact ? 42 : 48,
              minWidth: 48,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 14 : 20,
              vertical: widget.compact ? 10 : 12,
            ),
            decoration: BoxDecoration(
              color: bgGradient == null ? solidBg : null,
              gradient: bgGradient,
              borderRadius: BorderRadius.circular(12),
              border: border,
              boxShadow: shadows,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              switchInCurve: Curves.easeOutCubic,
              child: widget.isLoading
                  ? SizedBox(
                      key: const ValueKey('loading'),
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: fgColor,
                      ),
                    )
                  : Row(
                      key: ValueKey('lbl_${widget.label}'),
                      mainAxisSize: widget.fullWidth
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.leadingIcon != null) ...[
                          Icon(widget.leadingIcon, size: 18, color: fgColor),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: widget.compact ? 13 : 14,
                              fontWeight: FontWeight.w600,
                              color: fgColor,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        if (widget.trailingIcon != null) ...[
                          const SizedBox(width: 6),
                          AnimatedSlide(
                            offset: _hovered
                                ? const Offset(0.16, 0)
                                : Offset.zero,
                            duration: const Duration(milliseconds: 170),
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              widget.trailingIcon,
                              size: 17,
                              color: fgColor,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu mewah tanpa border tegas: memakai soft diffused shadow + rim halus,
/// serta sorotan kursor Champagne/Cypress tipis di Web/Desktop.
class HoverSpotlightCard extends StatefulWidget {
  const HoverSpotlightCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.backgroundColor,
    this.borderRadius = 16,
    this.onTap,
    this.useChampagneTint = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final bool useChampagneTint;

  @override
  State<HoverSpotlightCard> createState() => _HoverSpotlightCardState();
}

class _HoverSpotlightCardState extends State<HoverSpotlightCard> {
  bool _hovered = false;
  bool _pressed = false;
  Offset? _localPos;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final spotlightColor =
        widget.useChampagneTint ? colors.champagne : colors.brandPrimary;

    final cardContent = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(
        0,
        _hovered ? -2.0 : 0.0,
        0,
      ),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? colors.surface,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: _hovered
              ? spotlightColor.withValues(alpha: isDark ? 0.22 : 0.16)
              : colors.surfaceRim,
          width: 0.9,
        ),
        boxShadow: colors.cardShadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius - 0.5),
        child: CustomPaint(
          painter: _SpotlightPainter(
            center: _hovered ? _localPos : null,
            color: spotlightColor.withValues(alpha: isDark ? 0.075 : 0.05),
            topSheen: isDark ? Colors.white.withValues(alpha: 0.04) : null,
          ),
          child: Padding(
            padding: widget.padding,
            child: widget.child,
          ),
        ),
      ),
    );

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (event) {
        if (event.kind == PointerDeviceKind.mouse) {
          setState(() => _hovered = true);
        }
      },
      onHover: (event) {
        if (event.kind == PointerDeviceKind.mouse) {
          setState(() => _localPos = event.localPosition);
        }
      },
      onExit: (_) => setState(() {
        _hovered = false;
        _localPos = null;
      }),
      child: widget.onTap == null
          ? cardContent
          : GestureDetector(
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: () {
                triggerLightHaptic();
                widget.onTap!();
              },
              child: AnimatedScale(
                scale: _pressed ? 0.985 : 1.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: cardContent,
              ),
            ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.center,
    required this.color,
    this.topSheen,
  });

  final Offset? center;
  final Color color;
  final Color? topSheen;

  @override
  void paint(Canvas canvas, Size size) {
    if (topSheen != null) {
      canvas.drawLine(
        const Offset(12, 0.5),
        Offset(size.width - 12, 0.5),
        Paint()
          ..color = topSheen!
          ..strokeWidth = 1,
      );
    }
    final pos = center;
    if (pos == null) return;
    final rect = Offset.zero & size;
    final gradient = RadialGradient(
      center: Alignment(
        (pos.dx / size.width) * 2 - 1,
        (pos.dy / size.height) * 2 - 1,
      ),
      radius: 0.78,
      colors: [color, color.withValues(alpha: 0)],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.center != center ||
        oldDelegate.color != color ||
        oldDelegate.topSheen != topSheen;
  }
}

/// Pil indikator mengambang ber-shadow lembut yang meluncur mulus.
class SlidingSegmentedControl<T> extends StatelessWidget {
  const SlidingSegmentedControl({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
  });

  final List<({T value, String label})> items;
  final T selectedValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final selectedIndex = items
        .indexWhere((item) => item.value == selectedValue)
        .clamp(0, items.length - 1);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.elevatedWell,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / items.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 230),
                curve: Curves.easeOutCubic,
                left: segmentWidth * selectedIndex,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [
                      BoxShadow(
                        color: colors.ambientShadow,
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: items.map((item) {
                  final selected = item.value == selectedValue;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () {
                        if (!selected) {
                          triggerSelectionHaptic();
                          onChanged(item.value);
                        }
                      },
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? colors.inkPrimary
                                  : colors.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Angka KPI tabular dengan counter beranimasi halus.
class AnimatedNumberCounter extends StatelessWidget {
  const AnimatedNumberCounter({
    super.key,
    required this.value,
    this.style,
    this.suffix = '',
  });

  final int value;
  final TextStyle? style;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return Text(
          '${animatedValue.round()}$suffix',
          style: style ?? AppTypography.tabularKpi(color: colors.inkPrimary),
        );
      },
    );
  }
}

/// Cincin progres melingkar beranimasi halus via CustomPainter.
class CircularProgressRing extends StatelessWidget {
  const CircularProgressRing({
    super.key,
    required this.progress,
    this.size = 96,
    this.strokeWidth = 7,
    this.darkSurface = false,
    this.centerLabel,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final bool darkSurface;
  final String? centerLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final clamped = progress.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final pct = (value * 100).round();
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(
                  progress: value,
                  strokeWidth: strokeWidth,
                  trackColor: darkSurface
                      ? Colors.white.withValues(alpha: 0.1)
                      : colors.elevatedWell,
                  progressColor:
                      value >= 0.99 ? colors.verifiedText : colors.champagne,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerLabel ?? '$pct%',
                    style: AppTypography.tabularKpi(
                      fontSize: size * 0.22,
                      color: darkSurface
                          ? colors.darkInkPrimary
                          : colors.inkPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = strokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

/// Animasi masuk ringan berurutan (staggered fade + slide halus).
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
  });

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    final durationMs = (140 + (index * 35)).clamp(140, 280);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, childWidget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 8),
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}
