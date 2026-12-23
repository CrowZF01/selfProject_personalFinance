import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/logic/shiba_day.dart';

/// Taman tempat shiba bermain: langit sesuai jam, matahari atau bulan, awan yang bergeser pelan,
/// dua lapis bukit, rumput, dan bunga. Di mode gelap warnanya diredupkan supaya tidak silau.
class MeadowPainter extends CustomPainter {
  const MeadowPainter({required this.part, required this.dark, this.drift = 0});

  final DayPart part;
  final bool dark;

  /// 0..1 berulang; menggeser awan dan mengedipkan bintang.
  final double drift;

  /// Jarak garis tanah (tempat shiba berdiri) dari tepi bawah.
  static const double groundInset = 16;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final night = part == DayPart.night;
    final (skyTop, skyBottom, hillBack, hillFront) = switch (part) {
      DayPart.morning => (0xFFFFE6C2, 0xFFFFD2C6, 0xFFDCE3AE, 0xFFC3D798),
      DayPart.day => (0xFFCFEAF7, 0xFFFFF3DF, 0xFFCDE4AC, 0xFFB0D58C),
      DayPart.evening => (0xFFFFC9A3, 0xFFF9BFC6, 0xFFD3C895, 0xFFB9BC83),
      DayPart.night => (0xFF2A2646, 0xFF54456A, 0xFF44544C, 0xFF35443E),
    };

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(skyTop), Color(skyBottom)],
        ).createShader(Offset.zero & size),
    );

    if (night) {
      _stars(canvas, w, h);
      _moon(canvas, Offset(w * 0.86, h * 0.24), 15);
    } else {
      final sun = switch (part) {
        DayPart.morning => Offset(w * 0.14, h * 0.40),
        DayPart.day => Offset(w * 0.86, h * 0.22),
        _ => Offset(w * 0.86, h * 0.50),
      };
      final color = part == DayPart.evening ? const Color(0xFFFF9E6B) : const Color(0xFFFFCF6B);
      canvas.drawCircle(sun, 26, Paint()..color = color.withValues(alpha: 0.28));
      canvas.drawCircle(sun, 17, Paint()..color = color);
    }

    // Awan keluar di kanan lalu muncul lagi di kiri.
    final cloud = Paint()
      ..color = Colors.white.withValues(alpha: night ? 0.10 : 0.72);
    for (final (start, y, s) in const [(0.10, 0.20, 1.0), (0.58, 0.34, 0.72)]) {
      final x = ((start + drift) % 1.0) * (w + 90) - 45;
      _cloud(canvas, Offset(x, h * y), s, cloud);
    }

    // Bukit belakang.
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.74)
        ..cubicTo(w * 0.18, h * 0.52, w * 0.34, h * 0.58, w * 0.50, h * 0.72)
        ..cubicTo(w * 0.66, h * 0.52, w * 0.86, h * 0.50, w, h * 0.66)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = Color(hillBack),
    );
    // Rumput depan.
    final ground = h - groundInset;
    canvas.drawPath(
      Path()
        ..moveTo(0, ground - 14)
        ..quadraticBezierTo(w * 0.5, ground - 24, w, ground - 14)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = Color(hillFront),
    );
    _details(canvas, w, h, Color(hillBack), night);

    if (dark && !night) {
      canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0x4D1F1916));
    }
  }

  void _cloud(Canvas canvas, Offset c, double s, Paint paint) {
    canvas.drawPath(
      Path()
        ..addOval(Rect.fromCenter(center: c + Offset(-14 * s, 3 * s), width: 26 * s, height: 16 * s))
        ..addOval(Rect.fromCenter(center: c, width: 28 * s, height: 24 * s))
        ..addOval(Rect.fromCenter(center: c + Offset(15 * s, 3 * s), width: 28 * s, height: 17 * s)),
      paint,
    );
  }

  void _moon(Canvas canvas, Offset c, double r) {
    final full = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final bite = Path()
      ..addOval(Rect.fromCircle(center: c + Offset(r * 0.5, -r * 0.3), radius: r * 0.86));
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, bite),
      Paint()..color = const Color(0xFFFFE3A3),
    );
  }

  void _stars(Canvas canvas, double w, double h) {
    const spots = [
      (0.08, 0.18, 1.6), (0.20, 0.38, 1.2), (0.31, 0.12, 1.9), (0.44, 0.30, 1.2),
      (0.55, 0.10, 1.5), (0.67, 0.36, 1.3), (0.74, 0.14, 1.8), (0.95, 0.44, 1.4),
    ];
    for (var i = 0; i < spots.length; i++) {
      final (x, y, r) = spots[i];
      final twinkle = 0.6 + 0.4 * math.sin((drift * 24 + i * 0.37) * 2 * math.pi);
      canvas.drawCircle(
        Offset(w * x, h * y),
        r,
        Paint()..color = const Color(0xFFFFE9B8).withValues(alpha: twinkle.clamp(0.0, 1.0)),
      );
    }
  }

  /// Helai rumput dan bunga di tepi bawah.
  void _details(Canvas canvas, double w, double h, Color blade, bool night) {
    final grass = Paint()
      ..color = blade
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (final x in const [0.05, 0.24, 0.47, 0.71, 0.93]) {
      final base = Offset(w * x, h - 5);
      canvas.drawLine(base, base + const Offset(-4, -7), grass);
      canvas.drawLine(base, base + const Offset(0, -9), grass);
      canvas.drawLine(base, base + const Offset(4, -7), grass);
    }
    const petals = [0xFFFFFFFF, 0xFFFF9FB4, 0xFFFFE08A];
    var i = 0;
    for (final x in const [0.13, 0.36, 0.60, 0.83]) {
      final c = Offset(w * x, h - 8 + (i.isEven ? 0 : 3));
      final petal = Paint()
        ..color = Color(petals[i % petals.length]).withValues(alpha: night ? 0.45 : 0.95);
      for (var k = 0; k < 5; k++) {
        canvas.drawCircle(c + Offset.fromDirection(k * 2 * math.pi / 5, 2.6), 1.9, petal);
      }
      canvas.drawCircle(
        c,
        1.5,
        Paint()..color = const Color(0xFFF2A93B).withValues(alpha: night ? 0.5 : 1),
      );
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant MeadowPainter old) =>
      old.part != part || old.dark != dark || old.drift != drift;
}
