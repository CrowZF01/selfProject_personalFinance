import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// Latar halaman: gradien krem-aprikot dengan tiga bulatan warna lembut (di mode gelap: arang hangat).
/// Taruh di bawah isi layar (mis. `Scaffold(backgroundColor: Colors.transparent, body: PastelBackground(child: ...))`).
class PastelBackground extends StatelessWidget {
  const PastelBackground({super.key, required this.child});

  final Widget child;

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
    return Stack(
      clipBehavior: Clip.hardEdge,
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: const Alignment(-0.2, -1),
              end: const Alignment(0.2, 1),
              colors: AppColors.bgGradient,
            ),
          ),
        ),
        _blob(top: -70, left: -60, size: 270, color: AppColors.blobA),
        _blob(top: 300, right: -90, size: 280, color: AppColors.blobB),
        _blob(bottom: 40, left: -80, size: 290, color: AppColors.blobC),
        child,
      ],
    );
  }

  Widget _blob({
    double? top,
    double? left,
    double? right,
    double? bottom,
    required double size,
    required Color color,
  }) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
              stops: const [0, 0.7],
            ),
          ),
        ),
      ),
    );
  }
}
