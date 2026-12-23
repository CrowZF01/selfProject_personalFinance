import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/theme/app_theme.dart';

export '../core/art/shiba_art.dart' show ShibaPose;

/// Potongan dekat bagian [slot] dari [outfit], untuk ubin pilihan di halaman shiba.
class ShibaCloseUp extends StatelessWidget {
  const ShibaCloseUp({super.key, required this.slot, required this.outfit});

  final WearSlot slot;
  final ShibaOutfit outfit;

  @override
  Widget build(BuildContext context) {
    final svg = ShibaArt.closeUp(slot, outfit, dark: AppTheme.isDark);
    return SvgPicture.string(
      svg,
      key: ValueKey(svg),
      width: 54,
      height: 50,
      excludeFromSemantics: true,
    );
  }
}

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
    this.outfit,
  });

  final ShibaPose pose;
  final double size;
  final String? semanticLabel;

  /// Setelan yang ditampilkan; bawaan: yang sedang dipakai.
  final ShibaOutfit? outfit;

  /// Dibungkus pendengar tema: widget `const` tidak ikut dibangun ulang saat tema berganti,
  /// jadi tiap widget bergambar/berwarna menyimak [AppTheme.themeNotifier] sendiri.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, ShibaArt.wearing]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final svg = ShibaArt.svg(pose, dark: AppTheme.isDark, outfit: outfit);
    // Key wajib: SvgPicture.string tidak memuat ulang gambar bila hanya isi string yang berubah
    // (pembanding loader mengabaikan string), jadi tema baru tidak tampil tanpa key baru.
    // Topi boleh sedikit keluar dari kotak gambar, jadi pemotongannya dimatikan.
    return SvgPicture.string(
      svg,
      key: ValueKey(svg),
      allowDrawingOutsideViewBox: true,
      width: size,
      height: size * ShibaArt.aspect(pose),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
