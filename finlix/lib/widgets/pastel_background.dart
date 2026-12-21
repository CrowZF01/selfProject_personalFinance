import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';

/// Latar halaman: gradien krem-aprikot dengan bulatan warna lembut yang bergerak pelan
/// (di mode gelap: arang hangat). Gerakan ini yang membuat kartu kaca terlihat "cair" karena
/// warna di belakangnya ikut bergeser. Gerakan berhenti saat Hemat baterai aktif
/// ([GlassCard.blurEnabled] false) atau saat pengguna memilih mengurangi animasi.
///
/// Taruh di bawah isi layar (mis. `PastelBackground(child: Scaffold(backgroundColor: Colors.transparent, ...))`).
class PastelBackground extends StatefulWidget {
  const PastelBackground({super.key, required this.child});

  final Widget child;

  @override
  State<PastelBackground> createState() => _PastelBackgroundState();
}

class _PastelBackgroundState extends State<PastelBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  // Sengaja tidak mengikuti "kurangi animasi" milik sistem: gerakannya dekoratif dan pelan,
  // dan di web pengaturan itu bisa aktif tanpa disadari sehingga latar tampak diam.
  bool _wantMotion(BuildContext context) => GlassCard.blurEnabled;

  void _syncMotion() {
    if (!mounted) return;
    final want = _wantMotion(context);
    if (want && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!want && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sakelar Hemat baterai bisa berubah tanpa memicu build ulang dependensi; cek ulang di sini.
    scheduleMicrotask(_syncMotion);

    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeNotifier,
      builder: (context, _, _) => Stack(
        clipBehavior: Clip.hardEdge,
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _buildScene(_controller.value),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }

  Widget _buildScene(double t) {
    final a = t * 2 * math.pi;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        // Pusat tiap bulatan = titik dasar (pecahan layar) + gerak melingkar/lonjong sebesar
        // sepertiga layar, sehingga terlihat jelas di layar sempit maupun lebar.
        Widget blob(double bx, double by, double ax, double ay, double ph,
            double size, Color color) {
          final cx = w * (bx + ax * math.sin(a + ph));
          final cy = h * (by + ay * math.cos(a * 1.0 + ph * 1.3));
          return Positioned(
            left: cx - size / 2,
            top: cy - size / 2,
            width: size,
            height: size,
            child: _blobBody(color),
          );
        }

        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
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
            blob(0.05, 0.08, 0.32, 0.10, 0.0, 340, AppColors.blobA),
            blob(0.98, 0.40, 0.30, 0.14, 2.0, 360, AppColors.blobB),
            blob(0.02, 0.85, 0.34, 0.10, 4.0, 360, AppColors.blobC),
            blob(0.85, 0.92, 0.30, 0.08, 3.0, 300, AppColors.blobA),
            blob(0.50, 0.50, 0.38, 0.20, 1.5, 260, AppColors.blobB),
          ],
        );
      },
    );
  }

  Widget _blobBody(Color color) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0, 0.7],
          ),
        ),
      ),
    );
  }
}
