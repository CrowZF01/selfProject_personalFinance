import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/sticker_art.dart';
import '../core/data/default_categories.dart';
import '../core/theme/app_theme.dart';

/// Ikon stiker duotone FinLix: gambar SVG di atas wadah blob berwarna dengan tepi putih tebal.
///
/// - `StickerIcon.category('cat_coffee')` untuk kategori bawaan atau buatan sendiri.
/// - `StickerIcon('nav_home')` untuk kunci lain di [StickerArt.all] (navigasi/aksi); bila spec
///   tidak punya warna latar, hanya gambarnya yang ditampilkan.
class StickerIcon extends StatelessWidget {
  const StickerIcon(this.iconKey, {super.key, this.size = 44});

  factory StickerIcon.category(String categoryId, {Key? key, double size = 44}) {
    return StickerIcon(
      StickerArt.categoryKey[categoryId] ??
          DefaultCategories.byId(categoryId)?.stickerKey ??
          'shopping',
      key: key,
      size: size,
    );
  }

  final String iconKey;
  final double size;

  /// Dibungkus pendengar tema: widget `const` tidak ikut dibangun ulang saat tema berganti,
  /// jadi tiap widget bergambar/berwarna menyimak [AppTheme.themeNotifier] sendiri.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeNotifier,
      builder: (context, _, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final spec = StickerArt.all[iconKey] ?? StickerArt.all['shopping']!;
    final picture = SvgPicture.string(
      spec.svg,
      width: size * (spec.bg == null ? 1 : 0.68),
      height: size * (spec.bg == null ? 1 : 0.68),
    );
    if (spec.bg == null) {
      return SizedBox(width: size, height: size, child: picture);
    }

    var bg = Color(spec.bg!);
    if (AppTheme.isDark) {
      bg = Color.lerp(bg, const Color(0xFF2D2623), 0.55)!;
    }

    final r = spec.radii;
    final BorderRadius radius;
    if (r != null && r.length == 8) {
      Radius at(int i) => Radius.elliptical(size * r[i] / 100, size * r[i + 4] / 100);
      radius = BorderRadius.only(
        topLeft: at(0),
        topRight: at(1),
        bottomRight: at(2),
        bottomLeft: at(3),
      );
    } else {
      radius = BorderRadius.circular(size * 0.34);
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(
          color: AppTheme.isDark ? const Color(0x33FFFFFF) : Colors.white,
          width: size * 0.045,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB98A6A).withValues(alpha: AppTheme.isDark ? 0.0 : 0.22),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: picture,
    );
  }
}
