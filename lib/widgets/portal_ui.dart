import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/theme/app_theme.dart';
import '../models/pos_bkk_model.dart';
import '../models/screening_ticket_model.dart';
import 'sikekar_motion.dart';

/// Motif garis kontur topografi laut & koordinat super halus (alpha 0.06–0.11)
/// dengan ambient lighting tenang (Cypress + Champagne).
class TopographicContourPainter extends CustomPainter {
  TopographicContourPainter({
    this.lineColor = const Color(0x1857C4B1),
    this.brassColor = const Color(0x14B68D40),
    this.showAmbient = true,
  });

  final Color lineColor;
  final Color brassColor;
  final bool showAmbient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    if (showAmbient) {
      // Ambient lighting sangat halus (bukan orb neon)
      final cypressAmbient = RadialGradient(
        center: const Alignment(-0.7, -0.65),
        radius: 1.1,
        colors: [
          const Color(0xFF145249).withValues(alpha: 0.22),
          const Color(0xFF145249).withValues(alpha: 0),
        ],
      );
      canvas.drawRect(rect, Paint()..shader = cypressAmbient.createShader(rect));

      final champagneAmbient = RadialGradient(
        center: const Alignment(0.8, 0.75),
        radius: 0.95,
        colors: [
          const Color(0xFFB68D40).withValues(alpha: 0.07),
          const Color(0xFFB68D40).withValues(alpha: 0),
        ],
      );
      canvas.drawRect(rect, Paint()..shader = champagneAmbient.createShader(rect));
    }

    // Garis bujur / lintang super tipis
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 0.8;
    for (double x = 44; x < size.width; x += 56) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 44; y < size.height; y += 56) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Garis kontur topografi laut melengkung halus
    final contourPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var i = 0; i < 6; i++) {
      final offset = i * 26.0;
      final path = Path()
        ..moveTo(-20, size.height * 0.22 + offset)
        ..cubicTo(
          size.width * 0.28,
          size.height * 0.10 + offset,
          size.width * 0.56,
          size.height * 0.36 + offset,
          size.width + 20,
          size.height * 0.18 + offset,
        );
      canvas.drawPath(path, contourPaint);
    }

    final brassContour = Paint()
      ..color = brassColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (var i = 0; i < 2; i++) {
      final offset = i * 34.0;
      final path = Path()
        ..moveTo(-10, size.height * 0.68 + offset)
        ..quadraticBezierTo(
          size.width * 0.48,
          size.height * 0.55 + offset,
          size.width + 10,
          size.height * 0.74 + offset,
        );
      canvas.drawPath(path, brassContour);
    }
  }

  @override
  bool shouldRepaint(covariant TopographicContourPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.brassColor != brassColor ||
        oldDelegate.showAmbient != showAmbient;
  }
}

/// Emblem geometris bersih + Wordmark Playfair Display SiKekar.
class SikekarWordmark extends StatelessWidget {
  const SikekarWordmark({
    super.key,
    this.darkSurface = false,
    this.compact = false,
    this.badgeLabel = 'BKK CILACAP',
  });

  final bool darkSurface;
  final bool compact;
  final String badgeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final ink = darkSurface ? colors.darkInkPrimary : colors.inkPrimary;
    final badgeBg = darkSurface
        ? colors.champagne.withValues(alpha: 0.15)
        : colors.champagneTint;
    final badgeFg = colors.champagne;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 34 : 38,
          height: compact ? 34 : 38,
          decoration: BoxDecoration(
            gradient: colors.cypressGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Icon(
              Icons.shield_outlined,
              size: compact ? 18 : 20,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'SiKekar',
                style: AppTypography.displaySerif(
                  color: ink,
                  fontSize: compact ? 20 : 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Label kategori editorial kapital kecil.
class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.trailing,
    this.darkSurface = false,
  });

  final String text;
  final Widget? trailing;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.35,
              color: darkSurface ? colors.darkInkSecondary : colors.inkMuted,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Pill status semantik lembut tanpa border kasar.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.status,
  });

  final ScreeningStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final (fg, bg) = switch (status) {
      ScreeningStatus.terverifikasi => (colors.verifiedText, colors.verifiedBg),
      ScreeningStatus.menunggu => (colors.waitingText, colors.waitingBg),
      ScreeningStatus.tindakLanjut => (colors.alertText, colors.alertBg),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              status.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill risiko hasil evaluasi skrining mandiri.
class RiskPill extends StatelessWidget {
  const RiskPill({
    super.key,
    required this.risk,
  });

  final ScreeningRisk risk;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final (fg, bg) = switch (risk) {
      ScreeningRisk.rendah => (colors.verifiedText, colors.verifiedBg),
      ScreeningRisk.perhatian => (colors.waitingText, colors.waitingBg),
      ScreeningRisk.prioritasTindakLanjut => (colors.alertText, colors.alertBg),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        risk.label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Stempel paspor melingkar/kapsul halus beraksen Champagne Bronze.
class PassportStamp extends StatelessWidget {
  const PassportStamp({
    super.key,
    required this.label,
    this.isVerified = false,
  });

  final String label;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final tone = isVerified ? colors.verifiedText : colors.champagne;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: isVerified ? colors.verifiedBg : colors.champagneTint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: 0.45), width: 1),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.mono(
          color: tone,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

/// Penanda akademik berkelas untuk data simulasi.
class SimulationBadge extends StatelessWidget {
  const SimulationBadge({
    super.key,
    this.label = 'SIMULASI',
    this.darkSurface = false,
  });

  final String label;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: darkSurface
            ? Colors.white.withValues(alpha: 0.08)
            : colors.elevatedWell,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: darkSurface ? colors.darkInkSecondary : colors.inkSecondary,
        ),
      ),
    );
  }
}

/// Avatar inisial bernuansa botanical tenang (sage, eucalyptus, slate, bronze).
class BotanicalAvatar extends StatelessWidget {
  const BotanicalAvatar({
    super.key,
    required this.name,
    this.size = 38,
  });

  final String name;
  final double size;

  static const _botanicalPalette = [
    (bg: Color(0xFFE4ECE7), fg: Color(0xFF144B43)),
    (bg: Color(0xFFF3ECE0), fg: Color(0xFF7E5D21)),
    (bg: Color(0xFFE7EBEE), fg: Color(0xFF334A52)),
    (bg: Color(0xFFEAECE6), fg: Color(0xFF42544D)),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trimmed = name.trim();
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (trimmed.isNotEmpty ? trimmed.substring(0, math.min(2, trimmed.length)).toUpperCase() : 'SK');

    final slot =
        _botanicalPalette[name.hashCode.abs() % _botanicalPalette.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark ? slot.fg.withValues(alpha: 0.25) : slot.bg,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: size * 0.35,
            fontWeight: FontWeight.w700,
            color: isDark ? const Color(0xFFECF2F0) : slot.fg,
          ),
        ),
      ),
    );
  }
}

/// Baris daftar editorial dengan single hairline divider horizontal.
class LedgerRow extends StatelessWidget {
  const LedgerRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: colors.inkPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.42,
                      color: colors.inkSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onTap != null)
          InkWell(
            onTap: () {
              triggerLightHaptic();
              onTap!();
            },
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: content,
            ),
          )
        else
          content,
        if (showDivider) Divider(height: 1, thickness: 1, color: colors.surfaceRim),
      ],
    );
  }
}

/// Accordion FAQ/SOP halus dengan `AnimatedCrossFade`.
class EditorialAccordion extends StatefulWidget {
  const EditorialAccordion({
    super.key,
    required this.title,
    required this.body,
    this.initiallyExpanded = false,
    this.showDivider = true,
  });

  final String title;
  final String body;
  final bool initiallyExpanded;
  final bool showDivider;

  @override
  State<EditorialAccordion> createState() => _EditorialAccordionState();
}

class _EditorialAccordionState extends State<EditorialAccordion> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            triggerLightHaptic();
            setState(() => _expanded = !_expanded);
          },
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.inkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: colors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              widget.body,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: colors.inkSecondary,
              ),
            ),
          ),
          crossFadeState:
              _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 220),
          sizeCurve: Curves.easeOutCubic,
        ),
        if (widget.showDivider)
          Divider(height: 1, thickness: 1, color: colors.surfaceRim),
      ],
    );
  }
}

/// Modal bottom sheet ber-drag handle (mobile) atau dialog mewah (tablet/desktop).
Future<T?> showEditorialBottomSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
}) {
  final colors = context.sikekarColors;
  final width = MediaQuery.sizeOf(context).width;

  if (width >= 768) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: colors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: colors.surfaceRim, width: 0.9),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: AppTypography.displaySerif(
                              color: colors.inkPrimary,
                              fontSize: 21,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          constraints:
                              const BoxConstraints(minWidth: 48, minHeight: 48),
                          icon: Icon(Icons.close_rounded,
                              color: colors.inkSecondary),
                        ),
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.inkSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Divider(height: 1, thickness: 1, color: colors.surfaceRim),
                    const SizedBox(height: 16),
                    builder(dialogContext),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
      return Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: colors.cardShadows,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: colors.inkMuted.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    title,
                    style: AppTypography.displaySerif(
                      color: colors.inkPrimary,
                      fontSize: 20,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.inkSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Divider(height: 1, thickness: 1, color: colors.surfaceRim),
                  const SizedBox(height: 14),
                  builder(sheetContext),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Garis sobekan tiket model boarding pass (perforated divider).
class PerforatedDivider extends StatelessWidget {
  const PerforatedDivider({
    super.key,
    required this.backgroundColor,
    required this.lineColor,
  });

  final Color backgroundColor;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      width: double.infinity,
      child: CustomPaint(
        painter: _PerforatedPainter(
          cutoutColor: backgroundColor,
          dashColor: lineColor,
        ),
      ),
    );
  }
}

class _PerforatedPainter extends CustomPainter {
  _PerforatedPainter({
    required this.cutoutColor,
    required this.dashColor,
  });

  final Color cutoutColor;
  final Color dashColor;

  @override
  void paint(Canvas canvas, Size size) {
    final dashPaint = Paint()
      ..color = dashColor
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    double x = 16;
    final y = size.height / 2;
    while (x < size.width - 16) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dashWidth, size.width - 16), y),
        dashPaint,
      );
      x += dashWidth + dashSpace;
    }

    final cutoutPaint = Paint()..color = cutoutColor;
    const radius = 9.0;
    canvas.drawCircle(Offset(0, y), radius, cutoutPaint);
    canvas.drawCircle(Offset(size.width, y), radius, cutoutPaint);
  }

  @override
  bool shouldRepaint(covariant _PerforatedPainter oldDelegate) {
    return oldDelegate.cutoutColor != cutoutColor ||
        oldDelegate.dashColor != dashColor;
  }
}

/// Pola QR simulasi deterministik berbasis kode tiket.
class SimQrCodeBox extends StatelessWidget {
  const SimQrCodeBox({
    super.key,
    required this.code,
    this.size = 148,
    this.highContrastLight = false,
  });

  final String code;
  final double size;
  final bool highContrastLight;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final bg = highContrastLight ? Colors.white : colors.elevatedWell;
    final fg = highContrastLight ? const Color(0xFF0B1D1B) : colors.inkPrimary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          QrImageView(
            data: code,
            version: QrVersions.auto,
            size: size,
            backgroundColor: bg,
            eyeStyle: QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: fg,
            ),
            dataModuleStyle: QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: fg,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            code,
            style: AppTypography.mono(
              color: highContrastLight
                  ? const Color(0xFF52605C)
                  : colors.inkSecondary,
              fontSize: 11,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _SimQrPainter extends CustomPainter {
  _SimQrPainter({required this.data, required this.foreground});

  final String data;
  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = foreground;
    final seed = data.codeUnits.fold<int>(17, (acc, c) => acc * 31 + c);

    bool isFinder(int r, int c) {
      final topLeft = r < 7 && c < 7;
      final topRight = r < 7 && c >= grid - 7;
      final bottomLeft = r >= grid - 7 && c < 7;
      return topLeft || topRight || bottomLeft;
    }

    bool finderFilled(int r, int c) {
      final lr = r >= grid - 7 ? r - (grid - 7) : r;
      final lc = c >= grid - 7 ? c - (grid - 7) : c;
      if (lr == 0 || lr == 6 || lc == 0 || lc == 6) return true;
      if (lr >= 2 && lr <= 4 && lc >= 2 && lc <= 4) return true;
      return false;
    }

    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        bool filled;
        if (isFinder(r, c)) {
          filled = finderFilled(r, c);
        } else if (r == 6 || c == 6) {
          filled = (r + c).isEven;
        } else {
          final hash = ((r * 37 + c * 73 + seed) ^ (seed >> 3)) & 0xFF;
          filled = hash % 11 < 5;
        }
        if (filled) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell - 0.35, cell - 0.35),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SimQrPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.foreground != foreground;
  }
}

/// Kartu Paspor Kesehatan Eksekutif: 3D perspective tilt mengikuti kursor + foil sheen
/// sangat tipis + flip 180° sumbu Y saat diketuk "Balik Kartu".
class Interactive3DHealthPass extends StatefulWidget {
  const Interactive3DHealthPass({
    super.key,
    required this.participantName,
    required this.maskedIdentity,
    required this.ticketCode,
    required this.pos,
    required this.status,
    required this.hivPrivacyCode,
    required this.tbSummary,
    required this.qrLightBoost,
    required this.onToggleQrLightBoost,
    this.validityLabel = 'Siap Dipindai',
    this.issuedAtLabel,
    this.expiresAtLabel,
    this.declarationRoute,
    this.compact = false,
  });

  final String participantName;
  final String maskedIdentity;
  final String ticketCode;
  final PosBkkModel pos;
  final ScreeningStatus status;
  final String hivPrivacyCode;
  final String tbSummary;
  final bool qrLightBoost;
  final VoidCallback onToggleQrLightBoost;
  final String validityLabel;
  final String? issuedAtLabel;
  final String? expiresAtLabel;
  final String? declarationRoute;
  final bool compact;

  @override
  State<Interactive3DHealthPass> createState() =>
      _Interactive3DHealthPassState();
}

class _Interactive3DHealthPassState extends State<Interactive3DHealthPass>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );

  bool _showBack = false;
  Offset _pointerNorm = Offset.zero; // -1..1
  bool _hovered = false;

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    triggerLightHaptic();
    if (_showBack) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _showBack = !_showBack);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
        final h = widget.compact ? 420.0 : 500.0;

        return MouseRegion(
          onEnter: (event) {
            if (event.kind == PointerDeviceKind.mouse) {
              setState(() => _hovered = true);
            }
          },
          onHover: (event) {
            if (event.kind != PointerDeviceKind.mouse) return;
            final nx = ((event.localPosition.dx / w) * 2 - 1).clamp(-1.0, 1.0);
            final ny = ((event.localPosition.dy / h) * 2 - 1).clamp(-1.0, 1.0);
            setState(() => _pointerNorm = Offset(nx, ny));
          },
          onExit: (_) => setState(() {
            _hovered = false;
            _pointerNorm = Offset.zero;
          }),
          child: AnimatedBuilder(
            animation: _flipController,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_flipController.value);
              final flipAngle = t * math.pi;
              final isBackVisible = flipAngle > math.pi / 2;

              final tiltX = _hovered ? -_pointerNorm.dy * 0.045 : 0.0;
              final tiltY = _hovered ? _pointerNorm.dx * 0.055 : 0.0;

              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateX(tiltX)
                  ..rotateY(flipAngle + tiltY),
                child: isBackVisible
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _buildBackSide(context),
                      )
                    : _buildFrontSide(context),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFrontSide(BuildContext context) {
    final colors = context.sikekarColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = widget.qrLightBoost ? Colors.white : colors.surface;
    final inkPrimary =
        widget.qrLightBoost ? const Color(0xFF121817) : colors.inkPrimary;
    final inkSecondary =
        widget.qrLightBoost ? const Color(0xFF52605C) : colors.inkSecondary;

    return Container(
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: isDark && !widget.qrLightBoost
            ? Border.all(color: colors.surfaceRim, width: 0.9)
            : null,
        boxShadow: colors.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header gelap bermotif kontur laut
              Container(
                decoration: BoxDecoration(gradient: colors.darkPanelGradient),
                child: CustomPaint(
                  painter: TopographicContourPainter(
                    lineColor: Colors.white.withValues(alpha: 0.06),
                    brassColor: colors.champagne.withValues(alpha: 0.14),
                    showAmbient: true,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'EXECUTIVE HEALTH PASS · BKK',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.35,
                                  color: colors.champagne,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const SimulationBadge(
                              label: 'SIMULASI',
                              darkSurface: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.participantName,
                          style: AppTypography.displaySerif(
                            color: colors.darkInkPrimary,
                            fontSize: 21,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.maskedIdentity}  ·  ${widget.pos.name}',
                          style: AppTypography.mono(
                            color: colors.darkInkSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ColoredBox(
                color: cardSurface,
                child: PerforatedDivider(
                  backgroundColor: colors.canvas,
                  lineColor: colors.surfaceRim,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  widget.compact ? 16 : 20,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KODE TIKET',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.25,
                                  color: inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  widget.ticketCode,
                                  style: AppTypography.mono(
                                    color: inkPrimary,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            PassportStamp(
                              label: widget.pos.code,
                              isVerified: widget.status ==
                                  ScreeningStatus.terverifikasi,
                            ),
                            const SizedBox(height: 6),
                            StatusPill(status: widget.status),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: widget.compact ? 10 : 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: widget.qrLightBoost
                            ? const Color(0xFFEEF1EE)
                            : colors.elevatedWell,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            widget.validityLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: widget.status ==
                                      ScreeningStatus.terverifikasi
                                  ? colors.verifiedText
                                  : colors.champagne,
                            ),
                          ),
                          if (widget.expiresAtLabel != null)
                            Text(
                              'Berlaku s.d. ${widget.expiresAtLabel} (Simulasi)',
                              style: AppTypography.mono(
                                color: inkSecondary,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(height: widget.compact ? 10 : 14),
                    SimQrCodeBox(
                      code: widget.ticketCode,
                      size: widget.compact ? 120 : 148,
                      highContrastLight: widget.qrLightBoost,
                    ),
                    SizedBox(height: widget.compact ? 12 : 16),
                    if (!widget.compact) ...[
                      TactileButton(
                        label: widget.qrLightBoost
                            ? 'Matikan Mode Terang QR'
                            : 'Mode Terang QR (Kontras Tinggi)',
                        variant: TactileButtonVariant.secondary,
                        leadingIcon: widget.qrLightBoost
                            ? Icons.brightness_low_outlined
                            : Icons.brightness_high_outlined,
                        onPressed: widget.onToggleQrLightBoost,
                      ),
                      const SizedBox(height: 8),
                    ],
                    TactileButton(
                      label: 'Balik Kartu',
                      variant: TactileButtonVariant.ghost,
                      leadingIcon: Icons.flip_rounded,
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: _toggleFlip,
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Foil sheen tipis mengikuti kursor (hanya Web/desktop saat hover)
          if (_hovered)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(_pointerNorm.dx - 0.8, _pointerNorm.dy - 0.8),
                      end: Alignment(_pointerNorm.dx + 0.8, _pointerNorm.dy + 0.8),
                      colors: [
                        Colors.transparent,
                        colors.champagne.withValues(alpha: 0.07),
                        colors.brandPrimary.withValues(alpha: 0.05),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBackSide(BuildContext context) {
    final colors = context.sikekarColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.champagneBorder, width: 0.9),
        boxShadow: colors.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(gradient: colors.darkPanelGradient),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'KETENTUAN & PRIVASI PASPOR',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.25,
                      color: colors.champagne,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const SimulationBadge(label: 'SIMULASI', darkSurface: true),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LedgerRow(
                  title: 'Identitas Tersamarkan',
                  subtitle:
                      '${widget.participantName} · ${widget.maskedIdentity}',
                ),
                LedgerRow(
                  title: 'Zona Pos Karantina',
                  subtitle: '${widget.pos.name} (${widget.pos.officerCounter})',
                ),
                if (widget.declarationRoute != null &&
                    widget.declarationRoute!.isNotEmpty)
                  LedgerRow(
                    title: 'Deklarasi Perjalanan',
                    subtitle: widget.declarationRoute!,
                  ),
                if (widget.issuedAtLabel != null ||
                    widget.expiresAtLabel != null)
                  LedgerRow(
                    title: 'Masa Berlaku Tiket (24 Jam · Simulasi)',
                    subtitle:
                        'Terbit ${widget.issuedAtLabel ?? '-'} · Berlaku s.d. ${widget.expiresAtLabel ?? '-'}',
                  ),
                LedgerRow(
                  title: 'Status Skrining TB',
                  subtitle: widget.tbSummary,
                ),
                LedgerRow(
                  title: 'Pemisahan Akses HIV',
                  subtitle:
                      'Kode ${widget.hivPrivacyCode} terkunci ketat dan hanya dibuka konselor VCT resmi.',
                  showDivider: false,
                ),
                const SizedBox(height: 14),
                TactileButton(
                  label: 'Kembali ke Sisi Depan QR',
                  variant: TactileButtonVariant.primary,
                  leadingIcon: Icons.qr_code_2_rounded,
                  onPressed: _toggleFlip,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Frame pemindai QR gelap presisi dengan sudut Champagne & garis scan halus.
class QrScannerSimulationFrame extends StatefulWidget {
  const QrScannerSimulationFrame({
    super.key,
    required this.activeCode,
    this.isMatchValid = false,
  });

  final String activeCode;
  final bool isMatchValid;

  @override
  State<QrScannerSimulationFrame> createState() =>
      _QrScannerSimulationFrameState();
}

class _QrScannerSimulationFrameState extends State<QrScannerSimulationFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final frameAccent =
        widget.isMatchValid ? colors.verifiedText : colors.champagne;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 204,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: colors.darkPanelGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: colors.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: TopographicContourPainter(
                lineColor: Colors.white.withValues(alpha: 0.045),
                brassColor: colors.champagne.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _ScannerBracketPainter(accent: frameAccent),
            ),
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final y = 28 + (_controller.value * 144);
              return Positioned(
                left: 34,
                right: 34,
                top: y,
                child: Container(
                  height: 2,
                  color: frameAccent.withValues(alpha: 0.9),
                ),
              );
            },
          ),
          Positioned(
            top: 14,
            left: 16,
            right: 16,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.isMatchValid
                        ? 'TIKET VALID TERDETEKSI'
                        : 'KAMERA SIMULASI QR',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.15,
                      color: widget.isMatchValid
                          ? colors.verifiedText
                          : colors.darkInkSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const SimulationBadge(label: 'SIMULASI', darkSurface: true),
              ],
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.isMatchValid
                      ? Icons.verified_rounded
                      : Icons.qr_code_scanner_rounded,
                  size: 40,
                  color: widget.isMatchValid
                      ? colors.verifiedText
                      : colors.darkInkPrimary.withValues(alpha: 0.88),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.activeCode.isEmpty
                      ? 'Arahkan tiket QR BKK ke bingkai'
                      : widget.activeCode,
                  style: AppTypography.mono(
                    color: colors.darkInkPrimary,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerBracketPainter extends CustomPainter {
  _ScannerBracketPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final bracketPaint = Paint()
      ..color = accent
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    const padX = 32.0;
    const padY = 30.0;
    const len = 18.0;

    final left = padX;
    final right = size.width - padX;
    final top = padY;
    final bottom = size.height - padY;

    canvas.drawPath(
      Path()
        ..moveTo(left, top + len)
        ..lineTo(left, top)
        ..lineTo(left + len, top),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(right - len, top)
        ..lineTo(right, top)
        ..lineTo(right, top + len),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - len)
        ..lineTo(left, bottom)
        ..lineTo(left + len, bottom),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(right - len, bottom)
        ..lineTo(right, bottom)
        ..lineTo(right, bottom - len),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerBracketPainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}

/// Peta vektor Cilacap modern tanpa bingkai kaku: kontur laut, koridor rute melengkung,
/// beacon lembut di pos aktif, serta floating frosted info bar di bawah peta.
class CilacapVectorMap extends StatefulWidget {
  const CilacapVectorMap({
    super.key,
    required this.selectedPosCode,
    required this.onSelectPos,
    this.height = 228,
    this.showFloatingInfoBar = true,
    this.blendWithDarkPanel = false,
  });

  final String selectedPosCode;
  final ValueChanged<PosBkkModel> onSelectPos;
  final double height;
  final bool showFloatingInfoBar;
  final bool blendWithDarkPanel;

  @override
  State<CilacapVectorMap> createState() => _CilacapVectorMapState();
}

class _CilacapVectorMapState extends State<CilacapVectorMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beaconController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _beaconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final activePos = PosBkkCatalog.byCode(widget.selectedPosCode);

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.blendWithDarkPanel
            ? Colors.white.withValues(alpha: 0.025)
            : null,
        gradient: widget.blendWithDarkPanel ? null : colors.darkPanelGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: widget.blendWithDarkPanel ? null : colors.cardShadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          return Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _beaconController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _CilacapMapPainter(
                        selectedPosCode: widget.selectedPosCode,
                        progress: _beaconController.value,
                        emerald: const Color(0xFF43B09D),
                        champagne: colors.champagne,
                        muted: colors.darkInkSecondary,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 14,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'KORIDOR MARITIM & UDARA CILACAP',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.25,
                          color: colors.darkInkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '7°43′S 109°00′E',
                      style: AppTypography.mono(
                        color: colors.champagne,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              for (final pos in PosBkkCatalog.all)
                Positioned(
                  left: (w * pos.mapNormalizedX) - 24,
                  top: (h * pos.mapNormalizedY) - 24,
                  width: 48,
                  height: 48,
                  child: Tooltip(
                    message: pos.name,
                    child: InkWell(
                      onTap: () {
                        triggerLightHaptic();
                        widget.onSelectPos(pos);
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              for (final pos in PosBkkCatalog.all)
                Positioned(
                  left: math.max(
                    10.0,
                    math.min(w - 146, (w * pos.mapNormalizedX) + 12),
                  ),
                  top: (h * pos.mapNormalizedY) - 12,
                  child: IgnorePointer(
                    child: _MapPosChip(
                      pos: pos,
                      isSelected: pos.code == widget.selectedPosCode,
                    ),
                  ),
                ),
              if (widget.showFloatingInfoBar)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.44),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colors.champagne,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                activePos.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.darkInkPrimary,
                                ),
                              ),
                              Text(
                                '${activePos.operatingHours} (Simulasi)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.darkInkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MapPosChip extends StatelessWidget {
  const _MapPosChip({
    required this.pos,
    required this.isSelected,
  });

  final PosBkkModel pos;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? colors.champagne
            : Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${pos.code} · ${pos.mode == PosTransportMode.laut ? "Laut" : "Udara"}',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isSelected ? const Color(0xFF0A0F0E) : colors.darkInkPrimary,
        ),
      ),
    );
  }
}

class _CilacapMapPainter extends CustomPainter {
  _CilacapMapPainter({
    required this.selectedPosCode,
    required this.progress,
    required this.emerald,
    required this.champagne,
    required this.muted,
  });

  final String selectedPosCode;
  final double progress;
  final Color emerald;
  final Color champagne;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    TopographicContourPainter(
      lineColor: emerald.withValues(alpha: 0.11),
      brassColor: champagne.withValues(alpha: 0.09),
      showAmbient: true,
    ).paint(canvas, size);

    // Daratan Cilacap
    final mainland = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.58)
      ..quadraticBezierTo(w * 0.72, h * 0.55, w * 0.56, h * 0.68)
      ..quadraticBezierTo(w * 0.42, h * 0.73, w * 0.30, h * 0.61)
      ..quadraticBezierTo(w * 0.14, h * 0.49, 0, h * 0.57)
      ..close();
    canvas.drawPath(mainland, Paint()..color = const Color(0xFF132C28));
    canvas.drawPath(
      mainland,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // Nusa Kambangan
    final island = Path()
      ..moveTo(w * 0.06, h * 0.80)
      ..quadraticBezierTo(w * 0.32, h * 0.74, w * 0.52, h * 0.82)
      ..quadraticBezierTo(w * 0.46, h * 0.92, w * 0.16, h * 0.90)
      ..close();
    canvas.drawPath(island, Paint()..color = const Color(0xFF0F2420));

    // Garis rute melengkung animasi antara POS-01 & POS-02
    final pos1 = PosBkkCatalog.all[0];
    final pos2 = PosBkkCatalog.all[1];
    final p1 = Offset(w * pos1.mapNormalizedX, h * pos1.mapNormalizedY);
    final p2 = Offset(w * pos2.mapNormalizedX, h * pos2.mapNormalizedY);
    final ctrl = Offset((p1.dx + p2.dx) / 2 - 22, (p1.dy + p2.dy) / 2 - 26);

    final routePath = Path()
      ..moveTo(p1.dx, p1.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);

    canvas.drawPath(
      routePath,
      Paint()
        ..color = champagne.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Titik bergerak lembut sepanjang koridor rute
    for (final metric in routePath.computeMetrics()) {
      final tangent = metric.getTangentForOffset(metric.length * progress);
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          2.6,
          Paint()..color = champagne,
        );
      }
    }

    // Beacon lembut di titik pos aktif
    for (final pos in PosBkkCatalog.all) {
      final center = Offset(w * pos.mapNormalizedX, h * pos.mapNormalizedY);
      final isSelected = pos.code == selectedPosCode;
      if (isSelected) {
        final radius = 8 + (progress * 18);
        final alpha = (1.0 - progress).clamp(0.0, 1.0) * 0.45;
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..color = champagne.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
      canvas.drawCircle(
        center,
        isSelected ? 6.5 : 4.8,
        Paint()..color = isSelected ? champagne : muted,
      );
      canvas.drawCircle(
        center,
        2.2,
        Paint()..color = const Color(0xFF0A0F0E),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CilacapMapPainter oldDelegate) {
    return oldDelegate.selectedPosCode != selectedPosCode ||
        oldDelegate.progress != progress;
  }
}

/// Interactive Hourly Bar Chart (CustomPainter + tooltip hover/tap simulasi per jam).
class InteractiveHourlyBarChart extends StatefulWidget {
  const InteractiveHourlyBarChart({
    super.key,
    required this.stats,
    this.posFilter,
  });

  final List<HourlyQueueStat> stats;
  final String? posFilter;

  @override
  State<InteractiveHourlyBarChart> createState() =>
      _InteractiveHourlyBarChartState();
}

class _InteractiveHourlyBarChartState extends State<InteractiveHourlyBarChart> {
  int? _activeIndex;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final maxCount = widget.stats
        .map((s) => s.countForPos(widget.posFilter))
        .fold<int>(1, (a, b) => math.max(a, b));

    final activeStat =
        _activeIndex != null && _activeIndex! < widget.stats.length
            ? widget.stats[_activeIndex!]
            : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activeStat != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Pukul ${activeStat.hourLabel}.00 WIB · ${activeStat.countForPos(widget.posFilter)} peserta (Simulasi)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.champagne,
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Sentuh atau arahkan kursor ke batang grafik untuk detail jam (Simulasi).',
              style: TextStyle(fontSize: 12, color: colors.inkMuted),
            ),
          ),
        SizedBox(
          height: 158,
          child: CustomPaint(
            painter: _HourlyGridPainter(lineColor: colors.surfaceRim),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(widget.stats.length, (i) {
                final stat = widget.stats[i];
                final count = stat.countForPos(widget.posFilter);
                final ratio = count / maxCount;
                final isSelected = _activeIndex == i;

                return Expanded(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    onEnter: (_) => setState(() => _activeIndex = i),
                    onExit: (_) => setState(() => _activeIndex = null),
                    child: GestureDetector(
                      onTap: () {
                        triggerLightHaptic();
                        setState(() => _activeIndex = isSelected ? null : i);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '$count',
                              style: AppTypography.mono(
                                color: isSelected
                                    ? colors.champagne
                                    : colors.inkSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                            const SizedBox(height: 5),
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: ratio),
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              builder: (context, animRatio, _) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  height: math.max(12, 82 * animRatio),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(7),
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: isSelected
                                          ? [colors.champagne, colors.champagne]
                                          : [
                                              colors.brandPrimary,
                                              colors.brandSecondary,
                                            ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${stat.hourLabel}h',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? colors.inkPrimary
                                    : colors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Sumbu X: Jam layanan (WIB) · Sumbu Y: Jumlah peserta (Simulasi)',
          style: TextStyle(fontSize: 11, color: colors.inkMuted),
        ),
      ],
    );
  }
}

class _HourlyGridPainter extends CustomPainter {
  _HourlyGridPainter({required this.lineColor});

  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor.withValues(alpha: 0.65)
      ..strokeWidth = 0.8;
    for (final factor in [0.22, 0.5, 0.82]) {
      final y = size.height * factor;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyGridPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor;
  }
}

/// Animated Verification Donut Chart multi-segmen tenang + legenda persen.
class VerificationDonutChart extends StatelessWidget {
  const VerificationDonutChart({
    super.key,
    required this.verified,
    required this.waiting,
    required this.followUp,
  });

  final int verified;
  final int waiting;
  final int followUp;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    final total = math.max(1, verified + waiting + followUp);

    final segments = [
      (
        label: 'Terverifikasi',
        count: verified,
        color: colors.verifiedText,
      ),
      (
        label: 'Menunggu',
        count: waiting,
        color: colors.waitingText,
      ),
      (
        label: 'Tindak Lanjut',
        count: followUp,
        color: colors.alertText,
      ),
    ];

    return Row(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          builder: (context, anim, _) {
            return SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size.square(112),
                    painter: _DonutPainter(
                      progress: anim,
                      values: [
                        (verified / total, colors.verifiedText),
                        (waiting / total, colors.waitingText),
                        (followUp / total, colors.alertText),
                      ],
                      trackColor: colors.elevatedWell,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${verified + waiting + followUp}',
                        style: AppTypography.tabularKpi(
                          color: colors.inkPrimary,
                          fontSize: 22,
                        ),
                      ),
                      Text(
                        'Tiket',
                        style: TextStyle(fontSize: 10.5, color: colors.inkMuted),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: segments.map((seg) {
              final pct = ((seg.count / total) * 100).round();
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: seg.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        seg.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.inkSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: AppTypography.mono(
                        color: colors.inkPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(growable: false),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.progress,
    required this.values,
    required this.trackColor,
  });

  final double progress;
  final List<(double ratio, Color color)> values;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 12.0;
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    var startAngle = -math.pi / 2;
    for (final item in values) {
      if (item.$1 <= 0) continue;
      final sweep = (math.pi * 2 * item.$1) * progress;
      canvas.drawArc(
        rect,
        startAngle,
        math.max(0.02, sweep - 0.04),
        false,
        Paint()
          ..color = item.$2
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
      startAngle += math.pi * 2 * item.$1;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.values != values;
  }
}

/// Ambient radial tint tipis Cypress & Champagne untuk latar Mode Gelap (Noir Obsidian).
class ObsidianAmbientBackground extends StatelessWidget {
  const ObsidianAmbientBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) return child;
    final colors = context.sikekarColors;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _ObsidianAmbientPainter(
                cypress: colors.brandPrimary,
                champagne: colors.champagne,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _ObsidianAmbientPainter extends CustomPainter {
  _ObsidianAmbientPainter({
    required this.cypress,
    required this.champagne,
  });

  final Color cypress;
  final Color champagne;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final topRight = RadialGradient(
      center: const Alignment(0.85, -0.8),
      radius: 1.0,
      colors: [
        cypress.withValues(alpha: 0.08),
        cypress.withValues(alpha: 0),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = topRight.createShader(rect));

    final bottomLeft = RadialGradient(
      center: const Alignment(-0.85, 0.85),
      radius: 0.9,
      colors: [
        champagne.withValues(alpha: 0.055),
        champagne.withValues(alpha: 0),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = bottomLeft.createShader(rect));
  }

  @override
  bool shouldRepaint(covariant _ObsidianAmbientPainter oldDelegate) {
    return oldDelegate.cypress != cypress || oldDelegate.champagne != champagne;
  }
}

/// Helper format tanggal & jam ringkas lokal tanpa dependensi tambahan.
String formatSikekarTime(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$hh.$mm WIB';
}

String formatSikekarDateTime(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final month = months[(dt.month - 1).clamp(0, 11)];
  return '${dt.day.toString().padLeft(2, '0')} $month ${dt.year} · ${formatSikekarTime(dt)}';
}

/// Tombol ikon `?` lembut untuk membuka Keterangan Status & Istilah.
class GlossaryHelpButton extends StatelessWidget {
  const GlossaryHelpButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Keterangan Status & Istilah',
  });

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;
    return IconButton(
      onPressed: () {
        triggerLightHaptic();
        onPressed();
      },
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: EdgeInsets.zero,
      icon: Icon(
        Icons.help_outline_rounded,
        size: 18,
        color: colors.inkSecondary,
      ),
    );
  }
}

/// Sheet Keterangan Status & Istilah untuk pengguna awam maupun petugas.
Future<void> showStatusGlossarySheet(BuildContext context) {
  final colors = context.sikekarColors;
  return showEditorialBottomSheet<void>(
    context: context,
    title: 'Keterangan Status & Istilah',
    subtitle: 'Penjelasan status tiket skrining BKK Cilacap',
    builder: (sheetContext) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LedgerRow(
            title: 'Menunggu',
            subtitle:
                'Tiket QR sudah diterbitkan dan siap dipindai petugas saat Anda tiba di loket pos tujuan.',
            trailing: const StatusPill(status: ScreeningStatus.menunggu),
          ),
          LedgerRow(
            title: 'Terverifikasi',
            subtitle:
                'Petugas BKK telah mencocokkan identitas serta hasil skrining awal Anda di pos karantina.',
            trailing: const StatusPill(status: ScreeningStatus.terverifikasi),
          ),
          LedgerRow(
            title: 'Tindak Lanjut (Bukan Vonis / Penolakan)',
            subtitle:
                'Bukan diagnosis medis dan bukan penolakan perjalanan otomatis. Petugas mengarahkan Anda ke konsultasi tertutup atau pemeriksaan suhu/gejala ringan.',
            trailing: const StatusPill(status: ScreeningStatus.tindakLanjut),
          ),
          LedgerRow(
            title: 'Risiko Rendah',
            subtitle:
                'Tidak ditemukan gejala atau kontak erat pada skrining awal mandiri. Tetap jaga etika kesehatan perjalanan.',
            trailing: const RiskPill(risk: ScreeningRisk.rendah),
          ),
          LedgerRow(
            title: 'Perlu Evaluasi',
            subtitle:
                'Terdapat 1 atau lebih indikator yang perlu dikonfirmasi singkat secara sopan oleh petugas kesehatan di pos.',
            trailing: const RiskPill(risk: ScreeningRisk.perhatian),
            showDivider: false,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.elevatedWell,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Kerahasiaan HIV: Pertanyaan terkait layanan VCT/HIV tidak pernah dibuka di antrean loket umum dan hanya diakses petugas konseling berwenang.',
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: colors.inkSecondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TactileButton(
            label: 'Mengerti & Tutup',
            variant: TactileButtonVariant.secondary,
            onPressed: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      );
    },
  );
}

/// Tombol pil pengubah tema Terang / Gelap yang ramah sentuh (>= 48px target).
class ThemeTogglePill extends StatelessWidget {
  const ThemeTogglePill({
    super.key,
    required this.isDark,
    required this.onPressed,
    this.compact = false,
  });

  final bool isDark;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.sikekarColors;

    return Material(
      color: colors.elevatedWell,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 14,
              vertical: 8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 17,
                  color: colors.inkPrimary,
                ),
                if (!compact) ...[
                  const SizedBox(width: 7),
                  Text(
                    isDark ? 'Mode Terang' : 'Mode Gelap',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.inkPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
