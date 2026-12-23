import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../core/theme/app_colors.dart';

/// Menggambar satu jejak kaki shiba (bantalan besar + empat jari) berpusat di [center].
void drawPaw(
  Canvas canvas,
  Offset center,
  double size,
  Color color, {
  double angle = 0,
}) {
  final paint = Paint()..color = color;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  // Bantalan utama
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(0, size * 0.16),
      width: size * 0.62,
      height: size * 0.5,
    ),
    paint,
  );
  // Empat jari
  const toes = [
    Offset(-0.36, -0.16),
    Offset(-0.13, -0.38),
    Offset(0.13, -0.38),
    Offset(0.36, -0.16),
  ];
  for (final t in toes) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(t.dx * size, t.dy * size),
        width: size * 0.22,
        height: size * 0.27,
      ),
      paint,
    );
  }
  canvas.restore();
}

/// Satu jejak kaki kecil sebagai widget.
class PawMark extends StatelessWidget {
  const PawMark({super.key, required this.color, this.size = 16});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _PawMarkPainter(color));
}

class _PawMarkPainter extends CustomPainter {
  const _PawMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      drawPaw(canvas, size.center(Offset(0, size.height * 0.04)), size.width, color);

  @override
  bool shouldRepaint(covariant _PawMarkPainter old) => old.color != color;
}

/// Lapisan di atas seluruh aplikasi: setiap ketukan memunculkan jejak kaki shiba yang
/// membesar lalu memudar di titik sentuh. Tidak menghalangi ketukan (hanya mendengarkan).
///
/// Dipasang lewat `MaterialApp.builder`. Matikan dengan [PawTapLayer.enabled]
/// (pengaturan "Efek jejak kaki" di Profil).
class PawTapLayer extends StatefulWidget {
  const PawTapLayer({super.key, required this.child});

  static bool enabled = true;

  final Widget child;

  @override
  State<PawTapLayer> createState() => _PawTapLayerState();
}

class _Paw {
  _Paw(this.position, this.born, this.angle);
  final Offset position;
  final Duration born;
  final double angle;
}

class _PawTapLayerState extends State<PawTapLayer>
    with SingleTickerProviderStateMixin {
  static const _life = Duration(milliseconds: 650);
  final List<_Paw> _paws = [];
  final _random = math.Random();
  late final Ticker _ticker = createTicker(_onTick);
  Duration _now = Duration.zero;

  void _onTick(Duration elapsed) {
    _now = elapsed;
    _paws.removeWhere((p) => elapsed - p.born > _life);
    if (_paws.isEmpty) _ticker.stop();
    setState(() {});
  }

  void _onDown(PointerDownEvent e) {
    if (!PawTapLayer.enabled) return;
    if (_paws.length > 12) _paws.removeAt(0);
    if (!_ticker.isActive) {
      _now = Duration.zero;
      _ticker.start();
    }
    _paws.add(_Paw(e.localPosition, _now, (_random.nextDouble() - 0.5) * 0.8));
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (_paws.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _PawPainter(
                      paws: List.of(_paws),
                      now: _now,
                      life: _life,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PawPainter extends CustomPainter {
  _PawPainter({
    required this.paws,
    required this.now,
    required this.life,
    required this.color,
  });

  final List<_Paw> paws;
  final Duration now;
  final Duration life;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in paws) {
      final t = ((now - p.born).inMicroseconds / life.inMicroseconds)
          .clamp(0.0, 1.0);
      final grow = Curves.easeOutBack.transform(t);
      final paw = 18 + 10 * grow;
      final alpha = 0.75 * (1 - Curves.easeIn.transform(t));
      drawPaw(
        canvas,
        p.position.translate(0, -6 * t),
        paw,
        color.withValues(alpha: alpha),
        angle: p.angle,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PawPainter old) => true;
}
