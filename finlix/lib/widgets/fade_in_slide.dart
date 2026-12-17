import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_motion.dart';

/// Memunculkan [child] dengan fade + geser ringan. [index] memberi jeda
/// bertahap (maks. 8 langkah) supaya daftar masuk satu per satu.
class FadeInSlide extends StatefulWidget {
  final Widget child;
  final int index;

  const FadeInSlide({super.key, required this.child, this.index = 0});

  @override
  State<FadeInSlide> createState() => _FadeInSlideState();
}

class _FadeInSlideState extends State<FadeInSlide> {
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final steps = widget.index < 0 ? 0 : (widget.index > 8 ? 8 : widget.index);
    _timer = Timer(Duration(milliseconds: 40 + steps * 60), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return widget.child;
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: AppMotion.medium,
      curve: AppMotion.enter,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.05),
        duration: AppMotion.medium,
        curve: AppMotion.enter,
        child: widget.child,
      ),
    );
  }
}
