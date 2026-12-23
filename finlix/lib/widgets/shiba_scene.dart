import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/art/shiba_scene_art.dart';
import '../core/logic/shiba_day.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/haptics.dart';
import 'glass_card.dart';
import 'meadow_backdrop.dart';
import 'reactive_shiba.dart';

/// Adegan kecil shiba di taman: makan, menunggu di samping mangkuk, menguap, mengajak main bola,
/// meringkuk tidur, atau merayakan hari spesial. Dipakai di kartu mangkuk (`ShibaCard`).
///
/// Mode hemat baterai menghentikan geraknya; gambarnya tetap tampil.
class ShibaScene extends StatefulWidget {
  const ShibaScene({
    super.key,
    required this.activity,
    required this.part,
    required this.fill,
    this.holiday,
    this.height = 150,
    this.onTap,
  });

  final ShibaActivity activity;
  final DayPart part;

  /// Isi mangkuk 0..3 (`BowlState.fill`).
  final int fill;
  final Holiday? holiday;
  final double height;
  final VoidCallback? onTap;

  @override
  State<ShibaScene> createState() => _ShibaSceneState();
}

class _ShibaSceneState extends State<ShibaScene> with TickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 70),
  );
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void initState() {
    super.initState();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant ShibaScene old) {
    super.didUpdateWidget(old);
    _syncMotion();
  }

  void _syncMotion() {
    for (final c in [_loop, _drift]) {
      if (GlassCard.blurEnabled && !c.isAnimating) c.repeat();
      if (!GlassCard.blurEnabled && c.isAnimating) c.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _drift.dispose();
    _hop.dispose();
    super.dispose();
  }

  void _tapped() {
    Haptics.light();
    _hop.forward(from: 0);
    widget.onTap?.call();
  }

  Widget _svg(String name, String svg, double width, double height) => SvgPicture.string(
        svg,
        // Tanpa key baru, gambar tidak dimuat ulang saat tema atau isinya berganti.
        key: ValueKey('$name-${AppTheme.isDark}${ShibaArt.accessoryKey}'),
        width: width,
        height: height,
        excludeFromSemantics: true,
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, ShibaArt.wearing]),
      builder: (context, _) => SizedBox(
        height: widget.height,
        child: LayoutBuilder(builder: (context, box) => _scene(box.maxWidth)),
      ),
    );
  }

  Widget _scene(double w) {
    final h = widget.height;
    final festive = widget.holiday != null;
    // Kembang api hanya bagus di langit malam.
    final part = widget.holiday == Holiday.newYear && widget.activity == ShibaActivity.celebrating
        ? DayPart.night
        : widget.part;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _drift,
              builder: (context, _) => CustomPaint(
                painter: MeadowPainter(part: part, dark: AppTheme.isDark, drift: _drift.value),
              ),
            ),
          ),
        ),
        if (festive) ..._skyProps(w, h),
        ...switch (widget.activity) {
          ShibaActivity.eating => _eating(w, h),
          ShibaActivity.playing => _playing(w, h),
          ShibaActivity.sleeping => _sleeping(w, h),
          ShibaActivity.yawning => _seated(w, h, ShibaPose.yawn),
          ShibaActivity.waiting => _seated(w, h, ShibaPose.sit),
          ShibaActivity.resting => _seated(w, h, ShibaPose.happy),
          ShibaActivity.celebrating => _seated(w, h, ShibaPose.happy),
        },
      ],
    );
  }

  double get _ground => MeadowPainter.groundInset - 6;

  Widget _bowl(double width, {bool full = false}) {
    final fill = full ? 3 : widget.fill;
    final svg = switch (fill) {
      <= 0 => ShibaSceneArt.bowlEmpty,
      1 => ShibaSceneArt.bowlLow,
      2 => ShibaSceneArt.bowlHalf,
      _ => ShibaSceneArt.bowlFull,
    };
    return _svg('bowl$fill', svg, width, width * 0.56);
  }

  /// Duduk di tengah dengan mangkuk di sampingnya; hiasan hari spesial di sisi kiri.
  List<Widget> _seated(double w, double h, ShibaPose pose) {
    final size = (h - 34) / ShibaArt.aspect(pose);
    final left = (w - size) / 2 - 14;
    final prop = switch (widget.holiday) {
      Holiday.independence => _svg('flag', ShibaSceneArt.flag, 41, 88),
      Holiday.birthday => _svg('cake', ShibaSceneArt.cake, 62, 70),
      _ => null,
    };
    return [
      if (prop != null) Positioned(left: left - 58, bottom: _ground - 2, child: prop),
      Positioned(
        left: left,
        bottom: _ground,
        child: ReactiveShiba(pose: pose, size: size, onTap: widget.onTap),
      ),
      Positioned(left: left + size - 2, bottom: _ground - 2, child: _bowl(74)),
    ];
  }

  List<Widget> _skyProps(double w, double h) => switch (widget.holiday) {
        Holiday.eid => [
            for (final (x, y, s) in const [(0.07, 0.0, 1.0), (0.17, 14.0, 0.8), (0.67, 4.0, 0.92)])
              Positioned(
                left: w * x,
                top: y - 6,
                child: _svg('ketupat$x', ShibaSceneArt.ketupat, 36 * s, 69 * s),
              ),
          ],
        Holiday.newYear => [
            for (final (x, y) in const [(0.03, 12.0), (0.59, 22.0)])
              Positioned(
                left: w * x,
                top: y,
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (context, child) {
                    final p = (_loop.value * 3 + x) % 1.0;
                    return Opacity(
                      opacity: _loop.isAnimating ? (1 - p).clamp(0.0, 1.0) : 1,
                      child: Transform.scale(
                        scale: _loop.isAnimating ? 0.5 + 0.6 * Curves.easeOut.transform(p) : 1,
                        child: child,
                      ),
                    );
                  },
                  child: _svg('fireworks$x', ShibaSceneArt.fireworks, 84, 50),
                ),
              ),
          ],
        _ => const [],
      };

  /// Pembungkus pose tampak samping: ketukan membuatnya melompat kecil.
  Widget _tappable({required double width, required double height, required Widget child}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tapped,
        child: AnimatedBuilder(
          animation: _hop,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, -9 * math.sin(_hop.value * math.pi)),
            child: child,
          ),
          child: SizedBox(width: width, height: height, child: child),
        ),
      );

  /// Sudut bergelombang: [turns] kali per putaran [_loop].
  double _sway(double amplitude, int turns) =>
      _loop.isAnimating ? amplitude * math.sin(_loop.value * 2 * math.pi * turns) : 0;

  List<Widget> _eating(double w, double h) {
    final c = ShibaCoat.of(dark: AppTheme.isDark);
    final dh = h - 26, dw = dh / ShibaSceneArt.standAspect;
    final unit = dw / 288;
    final back = _svg('standBack', ShibaSceneArt.standBack(c), dw, dh);
    final tail = _svg('standTail', ShibaSceneArt.standTail(c), dw, dh);
    final body = _svg('standBody', ShibaSceneArt.standBody(c), dw, dh);
    final head = _svg('eatHead', ShibaSceneArt.eatHead(c), dw, dh);
    final bowl = _bowl(88.6 * unit, full: true);
    return [
      Positioned(
        left: (w - dw) / 2,
        bottom: _ground - 4,
        child: _tappable(
          width: dw,
          height: dh,
          child: AnimatedBuilder(
            animation: _loop,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                back,
                Transform.rotate(
                  angle: _sway(0.13, 9),
                  alignment: ShibaSceneArt.standTailPivot,
                  child: tail,
                ),
                body,
                Transform.rotate(
                  angle: _loop.isAnimating ? -0.05 + _sway(0.05, 14) : 0,
                  alignment: ShibaSceneArt.standHeadPivot,
                  child: head,
                ),
                Positioned(left: 203.7 * unit, top: 112.5 * unit, child: bowl),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _playing(double w, double h) {
    final c = ShibaCoat.of(dark: AppTheme.isDark);
    final dh = h - 24, dw = dh / ShibaSceneArt.playAspect;
    final unit = dw / 290;
    final left = (w - dw) / 2 + 22;
    final back = _svg('playBack', ShibaSceneArt.playBack(c), dw, dh);
    final tail = _svg('playTail', ShibaSceneArt.playTail(c), dw, dh);
    final body = _svg('playBody', ShibaSceneArt.playBody(c), dw, dh);
    final ball = _svg('ball', ShibaSceneArt.ball, 32 * unit, 32 * unit);
    return [
      Positioned(left: left - 58, bottom: _ground - 2, child: _bowl(62)),
      Positioned(
        left: left,
        bottom: _ground - 4,
        child: _tappable(
          width: dw,
          height: dh,
          child: AnimatedBuilder(
            animation: _loop,
            builder: (context, _) {
              // Dua lompatan kecil mengajak main, lalu bolanya bergulir sedikit dan kembali.
              final p = (_loop.value * 2) % 1.0;
              final hop = !_loop.isAnimating || p < 0.72
                  ? 0.0
                  : math.sin((p - 0.72) / 0.14 * math.pi).abs() * 6;
              final roll = !_loop.isAnimating || p < 0.3 || p > 0.7
                  ? 0.0
                  : math.sin((p - 0.3) / 0.4 * math.pi) * 12;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Transform.translate(
                    offset: Offset(0, -hop),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        back,
                        Transform.rotate(
                          angle: _sway(0.18, 16),
                          alignment: ShibaSceneArt.playTailPivot,
                          child: tail,
                        ),
                        body,
                      ],
                    ),
                  ),
                  Positioned(
                    left: 238 * unit + roll,
                    top: 143 * unit,
                    child: Transform.rotate(angle: roll / 9, child: ball),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ];
  }

  List<Widget> _sleeping(double w, double h) {
    final c = ShibaCoat.of(dark: AppTheme.isDark);
    final dh = h - 34, dw = dh / ShibaSceneArt.curlAspect;
    final left = (w - dw) / 2 - 10;
    final body = _svg('curlBody', ShibaSceneArt.curlBody(c), dw, dh);
    final front = _svg('curlFront', ShibaSceneArt.curlFront(c), dw, dh);
    return [
      Positioned(
        left: left,
        bottom: _ground - 6,
        child: _tappable(
          width: dw,
          height: dh,
          child: AnimatedBuilder(
            animation: _loop,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                Transform.scale(
                  scaleY: 1 + (_loop.isAnimating ? 0.018 + _sway(0.018, 2) : 0),
                  alignment: ShibaSceneArt.curlPivot,
                  child: body,
                ),
                front,
                if (_loop.isAnimating)
                  Positioned.fill(child: CustomPaint(painter: SleepLettersPainter(_loop.value * 2))),
              ],
            ),
          ),
        ),
      ),
      Positioned(left: left + dw + 2, bottom: _ground - 2, child: _bowl(62)),
    ];
  }
}

/// Dua huruf "z" yang melayang naik dari kepala shiba yang tidur.
class SleepLettersPainter extends CustomPainter {
  const SleepLettersPainter(this.phase);

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 2; i++) {
      final p = (phase + i / 2) % 1.0;
      final s = size.height * (0.07 + 0.05 * p);
      final x = size.width * (0.40 + 0.09 * p), y = size.height * (0.24 - 0.30 * p);
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + s, y)
          ..lineTo(x, y + s)
          ..lineTo(x + s, y + s),
        Paint()
          ..color = const Color(0xFFFFD166).withValues(alpha: math.sin(p * math.pi).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SleepLettersPainter old) => old.phase != phase;
}
