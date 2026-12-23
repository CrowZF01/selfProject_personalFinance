import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/ambient_clock.dart';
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

class _PastelBackgroundState extends State<PastelBackground> {
  /// Semua kartu kaca di halaman ini berbagi satu hitungan blur (lihat [GlassCard]).
  final BackdropKey _blurKey = BackdropKey();

  @override
  Widget build(BuildContext context) {
    // Sengaja tidak mengikuti "kurangi animasi" milik sistem: gerakannya dekoratif dan pelan,
    // dan di web pengaturan itu bisa aktif tanpa disadari sehingga latar tampak diam.
    final moving = GlassCard.blurEnabled && AmbientClock.runsIn(context);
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
                painter: PawPatternPainter(color: AppColors.pawPattern, moving: moving),
              ),
            ),
          ),
          BackdropGroup(backdropKey: _blurKey, child: widget.child),
        ],
      ),
    );
  }
}

/// Ubin jejak kaki yang diulang memenuhi layar. Satu putaran menggeser pola tepat satu ubin ke kanan
/// atas, jadi awal dan akhir putaran sama persis dan sambungannya tidak terlihat.
class PawPatternPainter extends CustomPainter {
  PawPatternPainter({required this.color, required this.moving})
      : super(repaint: moving ? AmbientClock.instance : null);

  final Color color;
  final bool moving;

  /// Lama satu putaran (detik).
  static const double period = 20;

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
    final drift = AmbientClock.instance.phase(period);
    canvas.clipRect(Offset.zero & size);
    canvas.translate((drift - 1) * tile.width, -drift * tile.height);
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
  bool shouldRepaint(covariant PawPatternPainter old) => old.color != color || old.moving != moving;
}
