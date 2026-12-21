import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'glass_card.dart';
import 'paw_tap_layer.dart';

/// Ledakan konfeti pastel (kotak, bulat, dan jejak kaki shiba) untuk perayaan kecil:
/// transaksi tersimpan, pot tercapai, kejutan di shiba. Jalan sendiri lalu menghapus diri.
///
/// Memakai Overlay root, jadi tetap tampil walau halaman pemanggil sudah ditutup.
class ConfettiBurst {
  ConfettiBurst._();

  static void show(BuildContext context, {Offset? origin}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final size = MediaQuery.maybeOf(context)?.size ?? const Size(400, 800);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: ConfettiOverlay(
          origin: origin ?? Offset(size.width / 2, size.height * 0.38),
          // Mode hemat baterai: partikel lebih sedikit.
          count: GlassCard.blurEnabled ? 44 : 16,
          onDone: () => entry.remove(),
        ),
      ),
    );
    overlay.insert(entry);
  }
}

class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    required this.origin,
    this.count = 44,
    this.onDone,
    this.seed,
  });

  final Offset origin;
  final int count;
  final VoidCallback? onDone;
  final int? seed;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class ConfettiPiece {
  ConfettiPiece(this.vx, this.vy, this.spin, this.size, this.color, this.shape, this.phase);
  final double vx, vy, spin, size, phase;
  final Color color;
  final int shape; // 0 kotak, 1 bulat, 2 jejak kaki
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..forward().whenComplete(() => widget.onDone?.call());
  late final List<ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(widget.seed);
    final palette = [
      AppColors.accent,
      const Color(0xFFF7B7C4),
      const Color(0xFFA8D8C0),
      const Color(0xFFA9CBEF),
      const Color(0xFFFFD98A),
      const Color(0xFFCDB8EE),
    ];
    _pieces = List.generate(widget.count, (i) {
      final ang = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 1.25;
      final speed = 260 + rnd.nextDouble() * 360;
      return ConfettiPiece(
        math.cos(ang) * speed,
        math.sin(ang) * speed,
        (rnd.nextDouble() - 0.5) * 12,
        6 + rnd.nextDouble() * 7,
        palette[rnd.nextInt(palette.length)],
        i % 7 == 0 ? 2 : rnd.nextInt(2),
        rnd.nextDouble() * math.pi * 2,
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(
          size: Size.infinite,
          painter: ConfettiPainter(_pieces, widget.origin, _c.value),
        ),
      ),
    );
  }
}

class ConfettiPainter extends CustomPainter {
  ConfettiPainter(this.pieces, this.origin, this.t);

  final List<ConfettiPiece> pieces;
  final Offset origin;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const gravity = 780.0;
    final secs = t * 2.0;
    final fade = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
    for (final p in pieces) {
      final pos = Offset(
        origin.dx + p.vx * secs * 0.8,
        origin.dy + p.vy * secs + 0.5 * gravity * secs * secs,
      );
      final color = p.color.withValues(alpha: fade);
      final paint = Paint()..color = color;
      if (p.shape == 2) {
        drawPaw(canvas, pos, p.size * 2.2, color, angle: p.spin * secs);
        continue;
      }
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.phase + p.spin * secs);
      // Kertas berputar: lebar mengecil-membesar seperti terbalik di udara.
      final flip = math.cos(p.phase + secs * 6).abs().clamp(0.25, 1.0);
      if (p.shape == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size * flip, height: p.size * 1.6),
            const Radius.circular(2),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.size * 0.5, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiPainter old) => old.t != t;
}
