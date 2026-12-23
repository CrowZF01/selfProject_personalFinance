import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/art/shiba_art.dart';
import '../core/art/shiba_look.dart';
import '../core/art/shiba_walk.dart';
import '../core/services/shiba_moments.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';

/// Shiba yang sesekali berjalan melintasi layar di atas bilah navigasi (gambar dan langkahnya di
/// [ShibaWalkPainter]). Hanya dekorasi: tidak menerima ketukan, dan berhenti saat mode hemat
/// baterai menyala. Begitu transaksi tersimpan ([ShibaMoments.saved]) ia lari melintas dengan koin
/// di mulutnya. Lama melintas dihitung dari lebar layar supaya telapaknya tidak meluncur.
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

  /// Seberapa cepat lari dibanding jalan (langkahnya ikut dipercepat, jadi tetap tidak meluncur).
  static const double runFactor = 1.9;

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
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _schedule(widget.firstDelay);
    ShibaMoments.saved.addListener(_runWithCoin);
  }

  void _schedule(Duration wait) {
    _timer = Timer(wait, () => _cross(run: false));
  }

  void _runWithCoin() {
    _timer?.cancel();
    // Tunggu halaman Catat menutup dulu supaya larinya terlihat.
    _timer = Timer(const Duration(milliseconds: 450), () => _cross(run: true));
  }

  Future<void> _cross({required bool run}) async {
    if (!mounted) return;
    if (GlassCard.blurEnabled && TickerMode.valuesOf(context).enabled) {
      _running = run;
      _ltr = run || _rnd.nextBool();
      final walk = WalkingShiba.crossingTime(MediaQuery.sizeOf(context).width, widget.size);
      _c.duration = run ? walk * (1 / WalkingShiba.runFactor) : walk;
      // Bila disela lari membawa koin, bagian di bawah ini tidak pernah dilanjutkan.
      await _c.forward(from: 0);
    }
    if (!mounted) return;
    final span = widget.maxGap.inMilliseconds - widget.minGap.inMilliseconds;
    _schedule(Duration(
      milliseconds:
          widget.minGap.inMilliseconds + (span <= 0 ? 0 : _rnd.nextInt(span)),
    ));
  }

  @override
  void dispose() {
    ShibaMoments.saved.removeListener(_runWithCoin);
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, ShibaArt.wearing]),
      builder: (context, _) => _walk(ShibaArt.look(dark: AppTheme.isDark)),
    );
  }

  Widget _walk(ShibaLook look) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            if (!_c.isAnimating) return const SizedBox.shrink();
            final w = widget.size;
            final screen = MediaQuery.sizeOf(context).width;
            final travelled = (screen + w) * _c.value;
            final seconds = _c.value * _c.duration!.inMilliseconds / 1000;
            final cadence = _running ? WalkingShiba.runFactor : 1.0;

            Widget dog = CustomPaint(
              key: const ValueKey('walking-shiba'),
              size: Size(w, w * ShibaWalkPainter.aspect),
              painter: ShibaWalkPainter(
                phase: (seconds * cadence / ShibaWalkPainter.cycleSeconds) % 1.0,
                look: look,
                dark: AppTheme.isDark,
                coin: _running,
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
      );
}
