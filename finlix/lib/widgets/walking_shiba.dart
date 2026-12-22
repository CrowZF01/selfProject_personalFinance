import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/art/shiba_walk.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';

/// Shiba yang sesekali berjalan melintasi layar di atas bilah navigasi (gambar dan langkahnya di
/// [ShibaWalkPainter]). Hanya dekorasi: tidak menerima ketukan, dan berhenti saat mode hemat
/// baterai menyala. Lama melintas dihitung dari lebar layar supaya telapaknya tidak meluncur.
class WalkingShiba extends StatefulWidget {
  const WalkingShiba({
    super.key,
    this.size = 132,
    this.bottomOffset = 78,
    this.firstDelay = const Duration(seconds: 8),
    this.minGap = const Duration(seconds: 20),
    this.maxGap = const Duration(seconds: 42),
  });

  /// Lebar gambar (tinggi mengikuti rasio).
  final double size;

  /// Jarak tepi bawah gambar dari tepi bawah area (tepat di atas bilah navigasi).
  final double bottomOffset;
  final Duration firstDelay;
  final Duration minGap;
  final Duration maxGap;

  /// Lama melintasi layar selebar [screenWidth] dengan gambar selebar [size].
  static Duration crossingTime(double screenWidth, double size) {
    final pixelsPerSecond =
        ShibaWalkPainter.unitsPerSecond * size / ShibaWalkPainter.boxWidth;
    return Duration(
      milliseconds: ((screenWidth + size) / pixelsPerSecond * 1000).round(),
    );
  }

  @override
  State<WalkingShiba> createState() => _WalkingShibaState();
}

class _WalkingShibaState extends State<WalkingShiba>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  final _rnd = math.Random();
  Timer? _timer;
  bool _ltr = true;

  @override
  void initState() {
    super.initState();
    _schedule(widget.firstDelay);
  }

  void _schedule(Duration wait) {
    _timer = Timer(wait, () async {
      if (!mounted) return;
      if (GlassCard.blurEnabled && TickerMode.valuesOf(context).enabled) {
        _ltr = _rnd.nextBool();
        _c.duration = WalkingShiba.crossingTime(
          MediaQuery.sizeOf(context).width,
          widget.size,
        );
        await _c.forward(from: 0);
      }
      if (!mounted) return;
      final span = widget.maxGap.inMilliseconds - widget.minGap.inMilliseconds;
      _schedule(Duration(
        milliseconds:
            widget.minGap.inMilliseconds + (span <= 0 ? 0 : _rnd.nextInt(span)),
      ));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeNotifier,
      builder: (context, _, _) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            if (!_c.isAnimating) return const SizedBox.shrink();
            final w = widget.size;
            final screen = MediaQuery.sizeOf(context).width;
            final travelled = (screen + w) * _c.value;
            final seconds = _c.value * _c.duration!.inMilliseconds / 1000;

            Widget dog = CustomPaint(
              key: const ValueKey('walking-shiba'),
              size: Size(w, w * ShibaWalkPainter.aspect),
              painter: ShibaWalkPainter(
                phase: (seconds / ShibaWalkPainter.cycleSeconds) % 1.0,
                dark: AppTheme.isDark,
              ),
            );
            // Gambar menghadap kanan; cerminkan bila berjalan ke kiri.
            if (!_ltr) dog = Transform.flip(flipX: true, child: dog);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: _ltr ? travelled - w : screen - travelled,
                  bottom: widget.bottomOffset,
                  child: RepaintBoundary(child: dog),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
