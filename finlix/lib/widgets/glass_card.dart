import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// Kartu "liquid glass": isi tembus pandang, blur latar, tepi putih tipis, sorot atas, bayangan lembut.
///
/// Blur (`BackdropFilter`) cukup berat di HP kelas menengah ke bawah, jadi pakai hemat:
/// kartu hero, bilah navigasi, dan beberapa kartu utama saja. Matikan blur global lewat
/// [GlassCard.blurEnabled] (nanti bisa jadi pengaturan "Hemat baterai"); kartu otomatis
/// berubah menjadi kartu solid berwarna krem tanpa blur.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 26,
    this.blur = true,
    this.onTap,
  });

  /// Sakelar global untuk menonaktifkan semua blur.
  static bool blurEnabled = true;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// Set false untuk kartu yang tidak butuh blur (mis. item daftar panjang).
  final bool blur;
  final VoidCallback? onTap;

  /// Dibungkus pendengar tema: widget `const` tidak ikut dibangun ulang saat tema berganti,
  /// jadi tiap widget bergambar/berwarna menyimak [AppTheme.themeNotifier] sendiri.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeNotifier,
      builder: (context, _, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final useBlur = blur && blurEnabled;
    // Kartu tanpa blur tetap berkilau & tembus pandang (tanpa BackdropFilter yang berat);
    // hanya Hemat baterai yang mengubahnya jadi kartu solid.
    final glassy = blurEnabled;

    final decoration = BoxDecoration(
      borderRadius: borderRadius,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: useBlur
            ? [AppColors.glassTop, AppColors.glassBottom]
            : glassy
                ? [
                    Color.lerp(AppColors.glassTop, AppColors.cardSurface, 0.3)!,
                    Color.lerp(AppColors.glassBottom, AppColors.cardSurface, 0.3)!,
                  ]
                : [AppColors.cardSurface, AppColors.cardSurfaceAlt],
      ),
      border: Border.all(color: AppColors.glassBorder, width: 1),
    );

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: content,
        ),
      );
    }

    Widget surface = DecoratedBox(decoration: decoration, child: content);
    if (glassy) {
      // Kaca cair: kilap pada tepi dan permukaan (garis sorot, pendar, tepi bergradien).
      surface = CustomPaint(
        foregroundPainter: _GlassPainter(
          radius: radius,
          dark: AppTheme.isDark,
        ),
        child: surface,
      );
    }
    if (useBlur) {
      // Kartu di satu halaman tidak saling menumpuk, jadi blurnya cukup dihitung sekali bersama-sama
      // (`BackdropGroup` dipasang oleh `PastelBackground`).
      surface = BackdropFilter.grouped(
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: surface,
      );
    }

    final Widget card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: AppColors.glassShadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: borderRadius, child: surface),
    );
    return onTap == null ? card : _PressScale(child: card);
  }
}

/// Kilap kaca: tepi bergradien (terang di sudut kiri atas, redup di kanan bawah),
/// pendar lembut di pojok kiri atas, dan garis sorot tipis di sisi atas.
class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.radius, required this.dark});

  final double radius;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final hi = dark ? 0.28 : 0.95;
    final lo = dark ? 0.04 : 0.28;

    // Pendar permukaan
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.85, -1.1),
          radius: 1.15,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.10 : 0.38),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    canvas.restore();

    // Tepi bergradien
    canvas.drawRRect(
      rrect.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: hi),
            Colors.white.withValues(alpha: lo),
            Colors.white.withValues(alpha: hi * 0.5),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(rect),
    );

    // Garis sorot tipis di sisi atas
    final inset = radius * 0.7;
    if (size.width > inset * 2 + 8) {
      canvas.drawLine(
        Offset(inset, 1.6),
        Offset(size.width - inset, 1.6),
        Paint()
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: dark ? 0.35 : 0.9),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(inset, 0, size.width - inset * 2, 2)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlassPainter old) =>
      old.radius != radius || old.dark != dark;
}

/// Kartu yang bisa diketuk sedikit mengecil saat ditekan, lalu kembali (terasa "empuk").
class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});

  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
