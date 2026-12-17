import 'package:flutter/material.dart';
import '../core/theme/app_motion.dart';

/// Teks nominal yang menghitung naik/turun dari angka lama ke angka baru.
/// Pertama kali tampil, angka menghitung dari 0.
class AnimatedAmount extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle? style;

  const AnimatedAmount({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.countUp,
      curve: AppMotion.enter,
      builder: (context, v, _) => Text(format(v), style: style),
    );
  }
}
