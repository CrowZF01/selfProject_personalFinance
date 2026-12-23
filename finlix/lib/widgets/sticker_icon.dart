import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/art/sticker_art.dart';
import '../core/data/default_categories.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';

/// Ikon stiker duotone FinLix: gambar SVG di atas wadah blob berwarna dengan tepi putih tebal.
///
/// - `StickerIcon.category('cat_coffee')` untuk kategori bawaan atau buatan sendiri.
/// - `StickerIcon.emoji(dompet.emoji)` untuk dompet dan pot.
/// - `StickerIcon('nav_home')` untuk kunci lain di [StickerArt.all] (navigasi/aksi); bila spec
///   tidak punya warna latar, hanya gambarnya yang ditampilkan.
class StickerIcon extends StatelessWidget {
  const StickerIcon(this.iconKey, {super.key, this.size = 44, this.bare = false});

  factory StickerIcon.category(String categoryId, {Key? key, double size = 44}) {
    return StickerIcon(
      StickerArt.categoryKey[categoryId] ??
          DefaultCategories.byId(categoryId)?.stickerKey ??
          'shopping',
      key: key,
      size: size,
    );
  }

  factory StickerIcon.emoji(String emoji, {Key? key, double size = 44, bool bare = false}) =>
      StickerIcon(StickerArt.forEmoji(emoji), key: key, size: size, bare: bare);

  final String iconKey;
  final double size;

  /// Hanya gambarnya, tanpa wadah berwarna (untuk ikon kecil di dalam tombol atau teks).
  final bool bare;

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
    final plain = bare || spec.bg == null;
    final picture = SvgPicture.string(
      spec.svg,
      // Tanpa key, gambar lama bertahan saat ikon di tempat yang sama berganti.
      key: ValueKey(iconKey),
      width: size * (plain ? 1 : 0.68),
      height: size * (plain ? 1 : 0.68),
      excludeFromSemantics: true,
    );
    if (plain) {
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

/// Ubin pilihan ikon untuk dompet dan pot.
class StickerChoice extends StatelessWidget {
  const StickerChoice({
    super.key,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: AppStrings.t('icon.${StickerArt.forEmoji(emoji)}'),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 56,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.accentSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: selected ? AppColors.accent : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: StickerIcon.emoji(emoji, size: 42),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppStrings.t('icon.${StickerArt.forEmoji(emoji)}'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.accentOnSoft : AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
