import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/shiba_art.dart';
import '../core/theme/app_theme.dart';

export '../core/art/shiba_art.dart' show ShibaPose;

/// Kepala shiba memakai aksesori [id], apa pun aksesori yang sedang dipilih (untuk daftar pilihan).
class AccessoryPreview extends StatelessWidget {
  const AccessoryPreview({super.key, required this.id, this.size = 72});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark;
    return SvgPicture.string(
      ShibaArt.avatarWith(id, dark: dark),
      key: ValueKey('accessory-$id-$dark'),
      width: size,
      height: size * ShibaArt.aspect(ShibaPose.avatar),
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
  });

  final ShibaPose pose;
  final double size;
  final String? semanticLabel;

  /// Dibungkus pendengar tema: widget `const` tidak ikut dibangun ulang saat tema berganti,
  /// jadi tiap widget bergambar/berwarna menyimak [AppTheme.themeNotifier] sendiri.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.themeNotifier, ShibaArt.accessory]),
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final dark = AppTheme.isDark;
    // Key wajib: SvgPicture.string tidak memuat ulang gambar bila hanya isi string yang berubah
    // (pembanding loader mengabaikan string), jadi tema baru tidak tampil tanpa key baru.
    return SvgPicture.string(
      ShibaArt.svg(pose, dark: dark),
      key: ValueKey('shiba-${pose.name}-${dark ? 'dark' : 'light'}${ShibaArt.accessoryKey}'),
      width: size,
      height: size * ShibaArt.aspect(pose),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
