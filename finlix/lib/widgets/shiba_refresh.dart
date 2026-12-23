import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/art/shiba_scene_art.dart';
import '../core/theme/app_theme.dart';
import 'glass_card.dart';

/// Tarik untuk memuat ulang: isi halaman turun dan shiba mengendus tanah di celahnya sampai
/// [onRefresh] selesai. [child] harus bisa digulir (pengganti `RefreshIndicator`).
class ShibaRefresh extends StatefulWidget {
  const ShibaRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Data lokal selesai dimuat seketika; tahan sebentar supaya shiba sempat terlihat.
  static const Duration minimumTime = Duration(milliseconds: 1300);
  static const double gap = 92;

  @override
  State<ShibaRefresh> createState() => _ShibaRefreshState();
}

class _ShibaRefreshState extends State<ShibaRefresh> with SingleTickerProviderStateMixin {
  late final AnimationController _sniff = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  RefreshIndicatorStatus? _status;

  bool get _busy =>
      _status == RefreshIndicatorStatus.snap || _status == RefreshIndicatorStatus.refresh;

  double get _open => switch (_status) {
        RefreshIndicatorStatus.drag => 40,
        RefreshIndicatorStatus.armed ||
        RefreshIndicatorStatus.snap ||
        RefreshIndicatorStatus.refresh =>
          ShibaRefresh.gap,
        _ => 0,
      };

  void _changed(RefreshIndicatorStatus? status) {
    if (!mounted) return;
    setState(() => _status = status);
    if (_busy && !_sniff.isAnimating && GlassCard.blurEnabled) {
      _sniff.repeat();
    } else if (!_busy && _sniff.isAnimating) {
      _sniff.stop();
    }
  }

  Future<void> _refresh() =>
      Future.wait([widget.onRefresh(), Future<void>.delayed(ShibaRefresh.minimumTime)]);

  @override
  void dispose() {
    _sniff.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          height: open,
          width: double.infinity,
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(),
          child: _status == null
              ? null
              : OverflowBox(
                  minHeight: ShibaRefresh.gap,
                  maxHeight: ShibaRefresh.gap,
                  alignment: Alignment.bottomCenter,
                  child: _SniffingShiba(animation: _sniff),
                ),
        ),
        Expanded(
          child: RefreshIndicator.noSpinner(
            onRefresh: _refresh,
            onStatusChange: _changed,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

/// Shiba menunduk yang mondar-mandir pelan sambil mengendus.
class _SniffingShiba extends StatelessWidget {
  const _SniffingShiba({required this.animation});

  final Animation<double> animation;

  static const double _width = 132;
  static const double _height = _width * ShibaSceneArt.standAspect;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark;
    final c = ShibaCoat.of(dark: dark);
    Widget layer(String name, String svg) => SvgPicture.string(
          svg,
          key: ValueKey('sniff-$name-$dark'),
          width: _width,
          height: _height,
          excludeFromSemantics: true,
        );
    final back = layer('back', ShibaSceneArt.standBack(c));
    final tail = layer('tail', ShibaSceneArt.standTail(c));
    final body = layer('body', ShibaSceneArt.standBody(c));
    final head = layer('head', ShibaSceneArt.sniffHead(c));

    return Center(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final a = animation.value * 2 * math.pi;
          final moving = animation.value > 0;
          return Transform.translate(
            offset: Offset(moving ? -34 * math.cos(a) : 0, 0),
            // Menghadap ke arah jalannya.
            child: Transform.flip(
              flipX: moving && math.sin(a) < 0,
              child: SizedBox(
                width: _width,
                height: _height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    back,
                    Transform.rotate(
                      angle: moving ? 0.14 * math.sin(a * 6) : 0,
                      alignment: ShibaSceneArt.standTailPivot,
                      child: tail,
                    ),
                    body,
                    Transform.rotate(
                      angle: moving ? 0.05 * math.sin(a * 5) : 0,
                      alignment: ShibaSceneArt.standHeadPivot,
                      child: head,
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
