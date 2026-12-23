import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/ambient_clock.dart';
import '../core/utils/haptics.dart';
import '../core/art/shiba_art.dart';
import 'confetti_burst.dart';
import 'glass_card.dart';
import 'paw_tap_layer.dart';
import 'shiba_mascot.dart';

export '../core/art/shiba_art.dart' show ShibaPose;

/// Shiba yang "hidup".
///
/// - Selalu: bernapas pelan; pada pose badan penuh ekornya bergoyang pelan.
/// - Sendiri tiap 2-5 detik (acak): melompat kecil, memiringkan kepala, menggeleng, atau
///   mengibas ekor cepat. Pose cemas lebih sering menggeleng. Pose ngantuk hanya bernapas
///   dan mengeluarkan huruf "z" yang melayang. Pose senang: ekor terus bergoyang cepat dan
///   kepala sering dimiringkan agak lama.
/// - Diketuk: memantul, tersenyum 1,4 detik, tiga jejak kaki naik, getar halus.
/// - Diketuk lima kali dalam 2 detik: melompat tiga kali, ekor mengibas, konfeti.
///
/// Pada pose badan penuh ekor dan kepala adalah lapisan sendiri
/// (lihat `ShibaArt.parts`), jadi menggeleng hanya menggerakkan kepala dan badan tetap diam.
/// Mode hemat baterai menghentikan gerak acak.
class ReactiveShiba extends StatefulWidget {
  const ReactiveShiba({
    super.key,
    required this.pose,
    this.size = 88,
    this.onTap,
    this.outfit,
  });

  final ShibaPose pose;
  final double size;
  final VoidCallback? onTap;

  /// Setelan yang ditampilkan; bawaan: yang sedang dipakai.
  final ShibaOutfit? outfit;

  @override
  State<ReactiveShiba> createState() => _ReactiveShibaState();
}

/// Jenis gerak acak.
enum _Act { hop, tilt, lean, shake, wag, jump }

class _ReactiveShibaState extends State<ReactiveShiba>
    with TickerProviderStateMixin {
  /// Lama satu tarikan napas dan satu ayunan ekor pelan (detik).
  static const double _breath = 2.8;
  static const double _wag = 1.6;

  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _act = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  final _rnd = math.Random();
  bool _happy = false;
  Timer? _happyTimer;
  Timer? _actTimer;
  _Act _kind = _Act.hop;
  final List<DateTime> _taps = [];

  // Gambar tiap lapisan yang sedang dan yang terakhir tampil. Gambar baru dimuat sesaat setelah
  // dipasang; selama itu gambar lama tetap terlihat supaya shiba tidak berkedip saat berganti baju.
  final Map<String, String> _shown = {};
  final Map<String, String> _previous = {};

  static final _bounce = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.16), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 1.16, end: 0.94), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.0), weight: 50),
  ]);

  @override
  void initState() {
    super.initState();
    _scheduleAct(first: true);
  }

  void _scheduleAct({bool first = false}) {
    // Sering: tiap 2-5 detik (gerak pertama lebih cepat supaya langsung terasa hidup).
    final ms = first ? 900 + _rnd.nextInt(1500) : 2200 + _rnd.nextInt(2800);
    _actTimer = Timer(Duration(milliseconds: ms), () {
      if (!mounted) return;
      final canMove = GlassCard.blurEnabled &&
          TickerMode.valuesOf(context).enabled &&
          !_tap.isAnimating &&
          !_act.isAnimating &&
          widget.pose != ShibaPose.sleepy &&
          widget.pose != ShibaPose.peekSleepy;
      if (canMove) _play(_pickAct());
      _scheduleAct();
    });
  }

  _Act _pickAct() {
    if (widget.pose == ShibaPose.peekWorried) {
      return _rnd.nextDouble() < 0.7 ? _Act.shake : _Act.tilt;
    }
    if (ShibaArt.isJoyful(widget.pose)) {
      return _rnd.nextDouble() < 0.75 ? _Act.lean : _Act.hop;
    }
    // Ekor hanya ada di pose badan penuh; pose kepala saja tidak mengibas.
    final full = ShibaArt.isFullBody(widget.pose);
    final pool = full
        ? [_Act.hop, _Act.tilt, _Act.shake, _Act.wag, _Act.wag]
        : [_Act.hop, _Act.tilt, _Act.shake];
    return pool[_rnd.nextInt(pool.length)];
  }

  void _play(_Act kind) {
    _kind = kind;
    _act.duration = Duration(
      milliseconds: switch (kind) {
        _Act.hop => 800,
        _Act.tilt => 1100,
        _Act.lean => 2400,
        _Act.shake => 1100,
        _Act.wag => 1800,
        _Act.jump => 1200,
      },
    );
    _act.forward(from: 0);
  }

  void _handleTap() {
    Haptics.light();
    final now = DateTime.now();
    _taps
      ..add(now)
      ..removeWhere((t) => now.difference(t) > const Duration(seconds: 2));
    if (_taps.length >= 5) {
      _taps.clear();
      _play(_Act.jump);
      Haptics.success();
      ConfettiBurst.show(
        context,
        origin: (context.findRenderObject() as RenderBox?)
            ?.localToGlobal(Offset(widget.size / 2, 0)),
      );
    }
    _tap.forward(from: 0);
    _happyTimer?.cancel();
    setState(() => _happy = true);
    _happyTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _happy = false);
    });
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _happyTimer?.cancel();
    _actTimer?.cancel();
    _tap.dispose();
    _act.dispose();
    super.dispose();
  }

  /// Satu lapisan (ekor, badan, atau kepala) setinggi [h].
  Widget _layer(String name, String svg, double h) {
    final last = _shown[name];
    if (last != svg) {
      if (last != null) _previous[name] = last;
      _shown[name] = svg;
    }
    SvgPicture picture(String svg, {WidgetBuilder? whileLoading}) => SvgPicture.string(
          svg,
          key: ValueKey(svg),
          width: widget.size,
          height: h,
          excludeFromSemantics: true,
          // Topi boleh sedikit keluar dari kotak gambar.
          allowDrawingOutsideViewBox: true,
          placeholderBuilder: whileLoading,
        );
    final previous = _previous[name];
    return picture(
      svg,
      whileLoading: previous == null ? null : (_) => picture(previous),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Widget const tidak ikut dibangun ulang saat tema berganti, jadi dengarkan sendiri.
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, ShibaArt.wearing]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final dark = AppTheme.isDark;
    final clock = AmbientClock.instance;
    final movement = GlassCard.blurEnabled && AmbientClock.runsIn(context);
    final shownPose = _happy &&
            (widget.pose == ShibaPose.peek ||
                widget.pose == ShibaPose.peekWorried ||
                widget.pose == ShibaPose.peekSleepy)
        ? ShibaPose.peekHappy
        : widget.pose;
    final h = widget.size * ShibaArt.aspect(shownPose);
    final full = ShibaArt.isFullBody(shownPose);
    final parts = full ? ShibaArt.parts(shownPose, dark: dark, outfit: widget.outfit) : null;
    final layers = parts == null
        ? null
        : [
            _layer('tail', parts.tail, h),
            _layer('torso', parts.torso, h),
            _layer('head', parts.head, h),
          ];
    final sleepy = shownPose == ShibaPose.sleepy;
    final joyful = ShibaArt.isJoyful(shownPose);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: SizedBox(
        width: widget.size,
        height: h,
        // Geraknya tidak ikut menggambar ulang isi kartu di sekitarnya.
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_tap, _act, if (movement) clock]),
            child: layers == null
                ? ShibaMascot(pose: shownPose, size: widget.size, outfit: widget.outfit)
                : null,
            builder: (context, child) {
              final idle = movement ? math.sin(clock.phase(_breath) * 2 * math.pi) : 0.0;
              final t = _tap.value;
              final a = _act.value;
              final acting = _act.isAnimating;

              var scale = _tap.isAnimating ? _bounce.transform(t) : 1.0;
              var hop = 0.0;
              var headAngle = 0.0;
              var fastTail = _happy || _tap.isAnimating;
              if (acting) {
                switch (_kind) {
                  case _Act.hop:
                    hop = math.sin(a * math.pi) * 12;
                    scale *= 1 + math.sin(a * math.pi) * 0.05;
                  case _Act.tilt:
                    headAngle = math.sin(a * math.pi) * 0.22;
                  case _Act.lean:
                    // Miring, tahan sebentar, lalu tegak lagi.
                    final k = (a < 0.5 ? a : 1 - a) / 0.2;
                    headAngle = Curves.easeInOut.transform(k.clamp(0.0, 1.0)) * 0.16;
                  case _Act.shake:
                    headAngle = math.sin(a * math.pi * 6) * 0.22 * (1 - a * 0.6);
                  case _Act.wag:
                    fastTail = true;
                  case _Act.jump:
                    // Tiga lompatan berturut-turut (tanpa berputar).
                    final k = (a * 3) % 1.0;
                    hop = math.sin(k * math.pi) * 16;
                    scale *= 1 + math.sin(k * math.pi) * 0.04;
                    fastTail = true;
                }
              }
              final tapWiggle = _tap.isAnimating
                  ? math.sin(t * math.pi * 5) * 0.12 * (1 - t)
                  : 0.0;

              // Ekor: pelan saat tenang, cepat dan lebar saat senang.
              final w = clock.phase(_wag) * 2 * math.pi;
              final tailAngle = !movement
                  ? 0.0
                  : sleepy
                      ? 0.05 * math.sin(w)
                      : fastTail
                          ? 0.22 * math.sin(w * 5)
                          : joyful
                              ? 0.15 * math.sin(w * 4)
                              : 0.10 * math.sin(w);

              final Widget body;
              if (layers != null) {
                body = SizedBox(
                  width: widget.size,
                  height: h,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Transform.rotate(
                        angle: tailAngle,
                        alignment: ShibaArt.tailPivot,
                        child: layers[0],
                      ),
                      layers[1],
                      Transform.rotate(
                        angle: headAngle + tapWiggle * 0.6,
                        alignment: ShibaArt.headPivot,
                        child: layers[2],
                      ),
                    ],
                  ),
                );
              } else {
                // Pose kepala saja: miring/geleng menggerakkan seluruh gambar dari bawah.
                body = Transform.rotate(
                  angle: headAngle + tapWiggle,
                  alignment: Alignment.bottomCenter,
                  child: child,
                );
              }

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Transform.translate(
                    offset: Offset(
                      0,
                      idle * 1.8 -
                          hop -
                          (_tap.isAnimating ? 6 * math.sin(t * math.pi) : 0),
                    ),
                    child: Transform.rotate(
                      angle: layers != null ? tapWiggle * 0.4 : 0,
                      alignment: Alignment.bottomCenter,
                      child: Transform.scale(
                        scale: scale,
                        alignment: Alignment.bottomCenter,
                        child: body,
                      ),
                    ),
                  ),
                  if (sleepy && movement)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _ZzzPainter(
                            phase: clock.phase(_breath),
                            color: AppColors.accentOnSoft,
                          ),
                        ),
                      ),
                    ),
                  if (_tap.isAnimating)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _PawBurstPainter(
                            t: t,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Tiga jejak kaki kecil yang melayang naik dari kepala shiba lalu memudar.
class _PawBurstPainter extends CustomPainter {
  _PawBurstPainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const spots = [(-0.42, -0.35, -0.5), (0.0, -0.55, 0.0), (0.42, -0.35, 0.5)];
    final rise = Curves.easeOut.transform(t);
    final alpha = (1 - Curves.easeIn.transform(t)).clamp(0.0, 1.0);
    for (final (dx, dy, ang) in spots) {
      final c = Offset(
        size.width / 2 + dx * size.width * (0.6 + 0.4 * rise),
        size.height * 0.25 + dy * size.height * rise,
      );
      drawPaw(canvas, c, 14, color.withValues(alpha: 0.85 * alpha), angle: ang);
    }
  }

  @override
  bool shouldRepaint(covariant _PawBurstPainter old) =>
      old.t != t || old.color != color;
}

/// Tiga huruf "z" kecil yang melayang naik dari kepala shiba yang mengantuk.
class _ZzzPainter extends CustomPainter {
  _ZzzPainter({required this.phase, required this.color});

  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final p = (phase + i / 3) % 1.0;
      final alpha = math.sin(p * math.pi).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: i == 1 ? 'Z' : 'z',
          style: TextStyle(
            color: color.withValues(alpha: 0.85 * alpha),
            fontSize: size.width * (0.1 + 0.05 * i + 0.04 * p),
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          size.width * 0.66 + math.sin(p * math.pi * 2) * size.width * 0.04 + i * 3,
          size.height * 0.28 - p * size.height * 0.3,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ZzzPainter old) =>
      old.phase != phase || old.color != color;
}
