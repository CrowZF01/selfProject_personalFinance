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

    final decoration = BoxDecoration(
      borderRadius: borderRadius,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: useBlur
            ? [AppColors.glassTop, AppColors.glassBottom]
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
    if (useBlur) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: surface,
      );
    }

    return DecoratedBox(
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
  }
}
