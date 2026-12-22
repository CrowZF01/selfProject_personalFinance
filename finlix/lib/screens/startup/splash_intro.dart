import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/art/shiba_art.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';

/// Animasi pembuka (~1,4 detik): shiba muncul dari balik papan nama FinLix, mengibas ekor,
/// lalu seluruh lapisan memudar dan memperlihatkan layar di bawahnya. Ketuk untuk melewati.
///
/// Warna latar sama dengan splash Android (`res/values*/colors.xml`) supaya sambungannya halus.
class SplashIntro extends StatefulWidget {
  const SplashIntro({super.key, required this.onDone});

  final VoidCallback onDone;

  static Color get background =>
      AppColors.isDark ? const Color(0xFF1F1916) : const Color(0xFFFFE0CC);

  @override
  State<SplashIntro> createState() => _SplashIntroState();
}

class _SplashIntroState extends State<SplashIntro>
    with SingleTickerProviderStateMixin {
  static const double _shibaW = 150;
  static const double _shibaH = _shibaW * 150 / 160;
  static const double _fadeStart = 0.8;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;
  bool _reduced = false;

  late final List<Widget> _layers = () {
    final p = ShibaArt.parts(ShibaPose.sit, dark: AppColors.isDark)!;
    Widget layer(String svg) => SvgPicture.string(
          svg,
          width: _shibaW,
          height: _shibaH,
          excludeFromSemantics: true,
        );
    return [layer(p.tail), layer(p.torso), layer(p.head), layer(p.front)];
  }();

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = AppMotion.reduced(context);
    if (_reduced) _c.duration = const Duration(milliseconds: 700);
    _c.forward();
  }

  void _skip() {
    if (_c.value < _fadeStart) _c.forward(from: _fadeStart);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final rise = _reduced
              ? 1.0
              : Curves.easeOutBack.transform((t / 0.38).clamp(0.0, 1.0));
          final fade = ((t - _fadeStart) / (1 - _fadeStart)).clamp(0.0, 1.0);
          final tail = _reduced ? 0.0 : 0.36 * math.sin(t * 2 * math.pi * 5);
          final head = _reduced || t < 0.38
              ? 0.0
              : 0.12 * math.sin((t - 0.38) / 0.42 * math.pi).clamp(0.0, 1.0);

          return Opacity(
            opacity: 1 - Curves.easeIn.transform(fade),
            child: Material(
              color: SplashIntro.background,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Bagian di bawah garis papan nama dipotong, jadi shiba tampak naik dari baliknya.
                    ClipRect(
                      child: SizedBox(
                        width: 220,
                        height: _shibaH,
                        child: Transform.translate(
                          offset: Offset(0, 14 + (1 - rise) * _shibaH),
                          child: Center(
                            child: SizedBox(
                              width: _shibaW,
                              height: _shibaH,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Transform.rotate(
                                    angle: tail,
                                    alignment: const Alignment(0.35, 0.6),
                                    child: _layers[0],
                                  ),
                                  _layers[1],
                                  Transform.rotate(
                                    angle: head,
                                    alignment: const Alignment(0, 0.333),
                                    child: _layers[2],
                                  ),
                                  _layers[3],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.glassBorder),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.glassShadow,
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Text(
                        'FinLix',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: AppColors.accentOnSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
