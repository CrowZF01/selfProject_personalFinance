import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/theme/app_theme.dart';

export '../core/art/shiba_art.dart' show ShibaPose;

/// Maskot shiba inu FinLix. Lebar = [size]; tinggi mengikuti rasio pose.
///
/// Dekoratif secara default (tidak dibaca pembaca layar). Beri [semanticLabel] bila
/// maskotnya membawa informasi.
class ShibaMascot extends StatelessWidget {
  const ShibaMascot({
    super.key,
    required this.pose,
    this.size = 96,
    this.semanticLabel,
  });

  final ShibaPose pose;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      ShibaArt.svg(pose, dark: AppTheme.isDark),
      width: size,
      height: size * ShibaArt.aspect(pose),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
