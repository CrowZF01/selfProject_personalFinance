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
    duration: const Duration(seconds: 26),
  );

  bool _wantMotion(BuildContext context) =>
      GlassCard.blurEnabled && !MediaQuery.disableAnimationsOf(context);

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
    return Stack(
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
        _blob(Alignment(-1.0 + 0.35 * math.sin(a), -0.95 + 0.25 * math.cos(a)),
            300, AppColors.blobA),
        _blob(Alignment(1.05 + 0.2 * math.cos(a * 1.0 + 1), -0.1 + 0.35 * math.sin(a + 2)),
            320, AppColors.blobB),
        _blob(Alignment(-1.05 + 0.3 * math.sin(a + 4), 0.85 + 0.2 * math.cos(a + 1)),
            330, AppColors.blobC),
        _blob(Alignment(0.7 + 0.35 * math.cos(a + 3), 0.95 + 0.15 * math.sin(a + 5)),
            260, AppColors.blobA),
        _blob(Alignment(0.0 + 0.6 * math.sin(a + 1.5), 0.25 + 0.4 * math.cos(a + 0.5)),
            220, AppColors.blobB),
      ],
    );
  }

  Widget _blob(Alignment alignment, double size, Color color) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: SizedBox(
          width: size,
          height: size,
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
      ),
    );
  }
}
