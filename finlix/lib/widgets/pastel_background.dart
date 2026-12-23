import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';

/// Latar halaman: gradien krem-aprikot (mode gelap: arang hangat) dengan jejak kaki shiba yang
/// melayang pelan tanpa henti. Gerakannya berhenti saat Hemat baterai aktif
/// ([GlassCard.blurEnabled] false); jejaknya tetap tampil.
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
    duration: const Duration(seconds: 20),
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
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: const Alignment(-0.2, -1),
                end: const Alignment(0.2, 1),
                colors: AppColors.bgGradient,
              ),
            ),
          ),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: PawPatternPainter(drift: _controller, color: AppColors.pawPattern),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Ubin jejak kaki yang diulang memenuhi layar. Satu putaran [drift] menggeser pola tepat satu ubin
/// ke kanan atas, jadi awal dan akhir putaran sama persis dan sambungannya tidak terlihat.
class PawPatternPainter extends CustomPainter {
  const PawPatternPainter({required this.drift, required this.color}) : super(repaint: drift);

  final Animation<double> drift;
  final Color color;

  static const Size tile = Size(212, 200);

  /// Posisi, kemiringan (derajat), dan skala tiap jejak di dalam satu ubin.
  static const List<(double, double, double, double)> _spots = [
    (34, 30, -18, 1.55),
    (138, 52, 24, 1.2),
    (84, 104, -30, 1.35),
    (182, 128, 12, 1.6),
    (38, 166, 26, 1.2),
    (128, 172, -14, 1.45),
  ];

  static final Path _paws = _tilePath();

  static Path _tilePath() {
    Rect oval(double x, double y, double rx, double ry) =>
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);
    final paw = Path()
      ..addOval(oval(0, 3.4, 4.8, 4))
      ..addOval(oval(-6.4, -0.8, 1.9, 2.4))
      ..addOval(oval(-2.4, -4.8, 2, 2.6))
      ..addOval(oval(2.4, -4.8, 2, 2.6))
      ..addOval(oval(6.4, -0.8, 1.9, 2.4));
    final path = Path();
    for (final (x, y, degrees, scale) in _spots) {
      final place = Matrix4.translationValues(x, y, 0)
          .multiplied(Matrix4.rotationZ(degrees * math.pi / 180))
          .multiplied(Matrix4.diagonal3Values(scale, scale, 1));
      path.addPath(paw.transform(place.storage), Offset.zero);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.clipRect(Offset.zero & size);
    canvas.translate((drift.value - 1) * tile.width, -drift.value * tile.height);
    final columns = (size.width / tile.width).ceil() + 1;
    final rows = (size.height / tile.height).ceil() + 1;
    for (var column = 0; column < columns; column++) {
      for (var row = 0; row < rows; row++) {
        canvas.save();
        canvas.translate(column * tile.width, row * tile.height);
        canvas.drawPath(_paws, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant PawPatternPainter old) => old.color != color || old.drift != drift;
}
