import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/haptics.dart';

/// Toples kaca dengan cairan yang naik sesuai [progress] (0..1).
/// Isinya animasi naik saat pertama tampil; di tengah toples ada [child] (mis. emoji pot).
/// Bila [progress] bertambah (top-up), sekeping koin jatuh ke dalam toples dulu.
class PotJar extends StatefulWidget {
  const PotJar({
    super.key,
    required this.progress,
    required this.liquid,
    this.size = 88,
    this.child,
  });

  final double progress;
  final Color liquid;
  final double size;
  final Widget? child;

  @override
  State<PotJar> createState() => _PotJarState();
}

class _PotJarState extends State<PotJar> with SingleTickerProviderStateMixin {
  late final AnimationController _coin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didUpdateWidget(covariant PotJar old) {
    super.didUpdateWidget(old);
    if (widget.progress > old.progress + 0.0001) {
      Haptics.success();
      _coin.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _coin.dispose();
    super.dispose();
  }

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
    final size = widget.size;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: widget.progress.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return CustomPaint(
                  painter: _JarPainter(
                    progress: value,
                    liquid: widget.liquid,
                    glass: AppColors.cardSurface,
                    rim: AppColors.borderStrong,
                    lid: AppColors.accent,
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(top: size * 0.12),
                      child: widget.child,
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _coin,
                builder: (context, _) => _coin.isAnimating
                    ? CustomPaint(painter: _CoinPainter(t: _coin.value))
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Koin emas yang jatuh dari atas, berputar (tampak menipis), lalu masuk ke mulut toples.
class _CoinPainter extends CustomPainter {
  _CoinPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final fall = Curves.easeIn.transform(t);
    final y = -size.height * 0.35 + fall * size.height * 0.55;
    final r = size.width * 0.1;
    final squash = (math.cos(t * math.pi * 4)).abs().clamp(0.25, 1.0);
    final alpha = t < 0.85 ? 1.0 : (1 - (t - 0.85) / 0.15);
    final c = Offset(size.width / 2, y);
    final rect = Rect.fromCenter(center: c, width: r * 2 * squash, height: r * 2);
    canvas.drawOval(rect, Paint()..color = const Color(0xFFF2C14E).withValues(alpha: alpha));
    canvas.drawOval(
      rect.deflate(r * 0.28),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.18
        ..color = const Color(0xFFD99A2B).withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(covariant _CoinPainter old) => old.t != t;
}

class _JarPainter extends CustomPainter {
  _JarPainter({
    required this.progress,
    required this.liquid,
    required this.glass,
    required this.rim,
    required this.lid,
  });

  final double progress;
  final Color liquid;
  final Color glass;
  final Color rim;
  final Color lid;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Badan toples
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.2, w * 0.76, h * 0.76),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(body, Paint()..color = glass.withValues(alpha: 0.55));

    // Cairan (dipotong mengikuti bentuk badan)
    if (progress > 0) {
      canvas.save();
      canvas.clipRRect(body);
      final top = body.top;
      final bodyH = body.height;
      final level = body.bottom - bodyH * progress;
      final amp = w * 0.025;
      final path = Path()..moveTo(body.left, body.bottom);
      path.lineTo(body.left, level);
      const steps = 24;
      for (var i = 0; i <= steps; i++) {
        final x = body.left + body.width * i / steps;
        final y = level + math.sin(i / steps * math.pi * 2) * amp;
        path.lineTo(x, y);
      }
      path.lineTo(body.right, body.bottom);
      path.close();
      canvas.drawPath(path, Paint()..color = liquid.withValues(alpha: 0.85));
      // Sorot di permukaan
      canvas.drawLine(
        Offset(body.left + body.width * 0.2, level + amp * 0.2),
        Offset(body.left + body.width * 0.45, level + amp * 0.2),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..strokeWidth = w * 0.025
          ..strokeCap = StrokeCap.round,
      );
      // jangan keluar dari bagian atas badan
      assert(level >= top - 1);
      canvas.restore();
    }

    // Tepi kaca
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035
        ..color = rim,
    );
    // Kilau kaca di kiri
    canvas.drawLine(
      Offset(body.left + body.width * 0.14, body.top + body.height * 0.2),
      Offset(body.left + body.width * 0.14, body.top + body.height * 0.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = w * 0.03
        ..strokeCap = StrokeCap.round,
    );

    // Tutup toples
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.06, w * 0.56, h * 0.17),
      Radius.circular(w * 0.07),
    );
    canvas.drawRRect(cap, Paint()..color = lid);
    canvas.drawRRect(
      cap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.02
        ..color = Colors.white.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant _JarPainter old) =>
      old.progress != progress ||
      old.liquid != liquid ||
      old.glass != glass ||
      old.rim != rim ||
      old.lid != lid;
}
