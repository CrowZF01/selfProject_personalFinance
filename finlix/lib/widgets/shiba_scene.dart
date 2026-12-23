import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/art/shiba_scene_art.dart';
import '../core/logic/shiba_day.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';
import 'meadow_backdrop.dart';
import 'reactive_shiba.dart';

/// Adegan mungil shiba di taman untuk kartu Home: makan, menunggu di samping mangkuk, menguap,
/// main bola, meringkuk tidur, atau merayakan hari spesial. Seluruh badannya selalu terlihat.
///
/// Mode hemat baterai menghentikan geraknya; gambarnya tetap tampil.
class ShibaScene extends StatefulWidget {
  const ShibaScene({
    super.key,
    required this.activity,
    required this.part,
    required this.fill,
    this.holiday,
  });

  final ShibaActivity activity;
  final DayPart part;

  /// Isi mangkuk 0..3 (`BowlState.fill`).
  final int fill;
  final Holiday? holiday;

  static const double width = 126;
  static const double height = 86;

  @override
  State<ShibaScene> createState() => _ShibaSceneState();
}

class _ShibaSceneState extends State<ShibaScene> with TickerProviderStateMixin {
  /// Tinggi tanah tempat benda berdiri.
  static const double _ground = 5;

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 70),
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
    super.dispose();
  }

  Widget _svg(String svg, double width, double height) => SvgPicture.string(
        svg,
        // Tanpa key baru, gambar tidak dimuat ulang saat tema, setelan, atau isinya berganti.
        key: ValueKey(svg),
        width: width,
        height: height,
        excludeFromSemantics: true,
        allowDrawingOutsideViewBox: true,
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, ShibaArt.wearing]),
      builder: (context, _) => SizedBox(
        width: ShibaScene.width,
        height: ShibaScene.height,
        child: _scene(),
      ),
    );
  }

  Widget _scene() {
    // Kembang api hanya bagus di langit malam.
    final part = widget.holiday == Holiday.newYear && widget.activity == ShibaActivity.celebrating
        ? DayPart.night
        : widget.part;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            // Taman digambar pada ukuran aslinya lalu dikecilkan.
            child: FittedBox(
              child: SizedBox(
                width: 210,
                height: 210 * ShibaScene.height / ShibaScene.width,
                child: AnimatedBuilder(
                  animation: _drift,
                  builder: (context, _) => CustomPaint(
                    painter: MeadowPainter(
                      part: part,
                      dark: AppTheme.isDark,
                      drift: _drift.value,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ..._skyProps(),
        ...switch (widget.activity) {
          ShibaActivity.eating => _eating(),
          ShibaActivity.playing => _playing(),
          ShibaActivity.sleeping => _sleeping(),
          ShibaActivity.yawning => _seated(ShibaPose.yawn),
          ShibaActivity.waiting => _seated(ShibaPose.sit),
          ShibaActivity.resting => _seated(ShibaPose.happy),
          ShibaActivity.celebrating => _seated(ShibaPose.happy),
        },
      ],
    );
  }

  Widget _bowl(double width, {bool full = false}) => _svg(
        switch (full ? 3 : widget.fill) {
          <= 0 => ShibaSceneArt.bowlEmpty,
          1 => ShibaSceneArt.bowlLow,
          2 => ShibaSceneArt.bowlHalf,
          _ => ShibaSceneArt.bowlFull,
        },
        width,
        width * 0.56,
      );

  /// Duduk dengan mangkuk di sampingnya; hiasan hari spesial di sisi kiri.
  List<Widget> _seated(ShibaPose pose) {
    const size = 64.0;
    final prop = switch (widget.holiday) {
      Holiday.independence => _svg(ShibaSceneArt.flag, 21, 45),
      Holiday.birthday => _svg(ShibaSceneArt.cake, 31, 35),
      _ => null,
    };
    final left = prop == null ? 20.0 : 31.0;
    return [
      if (prop != null) Positioned(left: 4, bottom: _ground - 1, child: prop),
      Positioned(left: left, bottom: _ground, child: ReactiveShiba(pose: pose, size: size)),
      Positioned(
        left: left + size + 1,
        bottom: _ground - 1,
        child: _bowl(prop == null ? 38 : 28),
      ),
    ];
  }

  List<Widget> _skyProps() => switch (widget.holiday) {
        Holiday.eid => [
            for (final (x, y, s) in const [(6.0, -3.0, 0.46), (100.0, 1.0, 0.40)])
              Positioned(left: x, top: y, child: _svg(ShibaSceneArt.ketupat, 36 * s, 69 * s)),
          ],
        Holiday.newYear => [
            for (final (x, y) in const [(2.0, 6.0), (82.0, 10.0)])
              Positioned(
                left: x,
                top: y,
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (context, child) {
                    final p = (_loop.value * 3 + x / 100) % 1.0;
                    return Opacity(
                      opacity: _loop.isAnimating ? 1 - p : 1,
                      child: Transform.scale(
                        scale: _loop.isAnimating ? 0.5 + 0.6 * Curves.easeOut.transform(p) : 1,
                        child: child,
                      ),
                    );
                  },
                  child: _svg(ShibaSceneArt.fireworks, 42, 25),
                ),
              ),
          ],
        _ => const [],
      };

  /// Sudut bergelombang: [turns] kali per putaran [_loop].
  double _sway(double amplitude, int turns) =>
      _loop.isAnimating ? amplitude * math.sin(_loop.value * 2 * math.pi * turns) : 0;

  List<Widget> _eating() {
    final look = ShibaArt.look(dark: AppTheme.isDark);
    const dh = 66.0, dw = dh / ShibaSceneArt.standAspect, unit = dw / 288;
    final back = _svg(ShibaSceneArt.standBack(look), dw, dh);
    final tail = _svg(ShibaSceneArt.standTail(look), dw, dh);
    final body = _svg(ShibaSceneArt.standBody(look), dw, dh);
    final head = _svg(ShibaSceneArt.eatHead(look), dw, dh);
    final bowl = _bowl(88.6 * unit, full: true);
    return [
      Positioned(
        left: (ShibaScene.width - dw) / 2,
        bottom: _ground - 1,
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
    ];
  }

  List<Widget> _playing() {
    final look = ShibaArt.look(dark: AppTheme.isDark);
    const dh = 64.0, dw = dh / ShibaSceneArt.playAspect, unit = dw / 290;
    const ballSize = 61.5 * unit;
    final back = _svg(ShibaSceneArt.playBack(look), dw, dh);
    final tail = _svg(ShibaSceneArt.playTail(look), dw, dh);
    final body = _svg(ShibaSceneArt.playBody(look), dw, dh);
    final ball = _svg(ShibaSceneArt.ball, ballSize, ballSize);
    return [
      Positioned(
        left: 5,
        bottom: _ground - 1,
        width: dw,
        height: dh,
        child: AnimatedBuilder(
          animation: _loop,
          builder: (context, _) {
            // Dua lompatan kecil mengajak main, lalu bolanya berguling sedikit dan kembali.
            final p = (_loop.value * 2) % 1.0;
            final hop = !_loop.isAnimating || p < 0.72
                ? 0.0
                : math.sin((p - 0.72) / 0.14 * math.pi).abs() * 4;
            final roll = !_loop.isAnimating || p < 0.3 || p > 0.7
                ? 0.0
                : math.sin((p - 0.3) / 0.4 * math.pi) * 5;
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
                  left: 235.2 * unit + roll,
                  top: 117.2 * unit,
                  child: Transform.rotate(angle: roll / 9, child: ball),
                ),
              ],
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _sleeping() {
    final look = ShibaArt.look(dark: AppTheme.isDark);
    const dh = 58.0, dw = dh / ShibaSceneArt.curlAspect;
    final body = _svg(ShibaSceneArt.curlBody(look), dw, dh);
    final front = _svg(ShibaSceneArt.curlFront(look), dw, dh);
    return [
      Positioned(
        left: 6,
        bottom: _ground - 2,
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
      Positioned(right: 3, bottom: _ground, child: _bowl(34)),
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
      final s = size.height * (0.09 + 0.06 * p);
      final x = size.width * (0.40 + 0.09 * p), y = size.height * (0.22 - 0.30 * p);
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + s, y)
          ..lineTo(x, y + s)
          ..lineTo(x + s, y + s),
        Paint()
          ..color = const Color(0xFFFFD166).withValues(alpha: math.sin(p * math.pi).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant SleepLettersPainter old) => old.phase != phase;
}
