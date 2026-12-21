import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';

/// Shiba tampak samping yang sesekali berjalan melintasi layar di atas bilah navigasi:
/// kaki bergantian secara diagonal (paha dan betis menekuk di lutut), badan naik-turun kecil,
/// kepala mengangguk, ekor bergoyang. Hanya dekorasi: tidak menerima ketukan, dan berhenti
/// total saat mode hemat baterai menyala.
///
/// Bagian tubuh adalah lapisan SVG terpisah (`ShibaArt.walk*`) yang diputar di sendinya,
/// jadi gambar diurai sekali dan tiap frame hanya mengubah transformasi.
class WalkingShiba extends StatefulWidget {
  const WalkingShiba({
    super.key,
    this.size = 120,
    this.bottomOffset = 78,
    this.firstDelay = const Duration(seconds: 8),
    this.minGap = const Duration(seconds: 20),
    this.maxGap = const Duration(seconds: 42),
    this.walkDuration = const Duration(seconds: 9),
  });

  /// Lebar gambar (tinggi mengikuti rasio).
  final double size;

  /// Jarak kaki shiba dari tepi bawah area (tepat di atas bilah navigasi).
  final double bottomOffset;
  final Duration firstDelay;
  final Duration minGap;
  final Duration maxGap;
  final Duration walkDuration;

  @override
  State<WalkingShiba> createState() => _WalkingShibaState();
}

class _WalkingShibaState extends State<WalkingShiba>
    with SingleTickerProviderStateMixin {
  static const double _gaitMs = 1400; // satu siklus langkah
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.walkDuration,
  );
  final _rnd = math.Random();
  Timer? _timer;
  bool _ltr = true;
  final Map<bool, _Layers> _cache = {};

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

  _Layers _layers(bool dark) => _cache.putIfAbsent(dark, () {
        final w = widget.size;
        final h = w * ShibaArt.walkAspect;
        Widget layer(String name, String svg) => SvgPicture.string(
              svg,
              key: ValueKey('walk-$name-${dark ? 'dark' : 'light'}-$w'),
              width: w,
              height: h,
              excludeFromSemantics: true,
            );
        final xs = ShibaArt.walkLegX;
        // Urutan xs: belakang jauh, depan jauh, belakang dekat, depan dekat.
        return _Layers(
          shadow: layer('shadow', ShibaArt.walkShadow(dark: dark)),
          tail: layer('tail', ShibaArt.walkTail(dark: dark)),
          torso: layer('torso', ShibaArt.walkTorso(dark: dark)),
          head: layer('head', ShibaArt.walkHead(dark: dark)),
          thighs: [
            for (var i = 0; i < 4; i++)
              layer('thigh$i', ShibaArt.walkThigh(xs[i], far: i < 2, dark: dark)),
          ],
          shins: [
            for (var i = 0; i < 4; i++)
              layer('shin$i', ShibaArt.walkShin(xs[i], far: i < 2, dark: dark)),
          ],
        );
      });

  /// Sudut pinggul (derajat) untuk fase langkah [p] (0..1): -18 -> 18 -> -18.
  static double _hipDeg(double p) {
    final tri = p < 0.5 ? p * 2 : (1 - p) * 2;
    return -18 + 36 * tri;
  }

  /// Lutut menekuk hanya saat kaki diayun ke depan (paruh kedua siklus).
  static double _kneeDeg(double p) =>
      p < 0.5 ? 0 : 44 * math.sin((p - 0.5) * 2 * math.pi);

  static double _rad(double deg) => deg * math.pi / 180;

  Alignment _pivot(double x, double y) =>
      Alignment(x / 230 * 2 - 1, y / 160 * 2 - 1);

  Widget _leg(int i, double phase, _Layers l) {
    final x = ShibaArt.walkLegX[i];
    return Transform.rotate(
      angle: _rad(_hipDeg(phase)),
      alignment: _pivot(x, ShibaArt.walkHipY),
      child: Stack(
        children: [
          Transform.rotate(
            angle: _rad(_kneeDeg(phase)),
            alignment: _pivot(x, ShibaArt.walkKneeY),
            child: l.shins[i],
          ),
          l.thighs[i],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeNotifier,
      builder: (context, _, _) {
        final l = _layers(AppTheme.isDark);
        final w = widget.size;
        final h = w * ShibaArt.walkAspect;
        return IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              if (!_c.isAnimating) return const SizedBox.shrink();
              final screen = MediaQuery.sizeOf(context).width;
              final ms = _c.value * widget.walkDuration.inMilliseconds;
              final p = (ms / _gaitMs) % 1.0;
              final pB = (p + 0.5) % 1.0;
              final sec = ms / 1000;
              final bob = (1 - math.cos(p * 4 * math.pi)) / 2 * 3 * (w / 230);
              final wag = 2 + 12 * math.sin(sec * 2 * math.pi / 0.9);
              final nod = 0.5 + 2.5 * math.sin(sec * 2 * math.pi / 1.4);
              final travel = screen + w;
              final x = _ltr
                  ? -w + travel * _c.value
                  : screen - travel * _c.value;

              Widget dog = SizedBox(
                width: w,
                height: h,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    l.shadow,
                    _leg(0, p, l),
                    _leg(1, pB, l),
                    Transform.translate(
                      offset: Offset(0, -bob),
                      child: Stack(
                        children: [
                          Transform.rotate(
                            angle: _rad(wag),
                            alignment: _pivot(
                              ShibaArt.walkTailPivotX,
                              ShibaArt.walkTailPivotY,
                            ),
                            child: l.tail,
                          ),
                          l.torso,
                          Transform.rotate(
                            angle: _rad(nod),
                            alignment: _pivot(
                              ShibaArt.walkHeadPivotX,
                              ShibaArt.walkHeadPivotY,
                            ),
                            child: l.head,
                          ),
                        ],
                      ),
                    ),
                    _leg(2, pB, l),
                    _leg(3, p, l),
                  ],
                ),
              );
              // Gambar menghadap kanan; cerminkan bila berjalan ke kiri.
              if (!_ltr) {
                dog = Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(-1, 1, 1),
                  child: dog,
                );
              }
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(left: x, bottom: widget.bottomOffset, child: dog),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _Layers {
  const _Layers({
    required this.shadow,
    required this.tail,
    required this.torso,
    required this.head,
    required this.thighs,
    required this.shins,
  });

  final Widget shadow;
  final Widget tail;
  final Widget torso;
  final Widget head;
  final List<Widget> thighs;
  final List<Widget> shins;
}
