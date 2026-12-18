import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Palet "Shiba Pastel".
///
/// Mode terang mengikuti bulu shiba inu: aprikot, krem, dan cokelat hangat dengan aksen merah muda.
/// Mode gelap = shiba *black and tan*: arang hangat dengan aksen cokelat muda.
///
/// Catatan nama: token `mint*`, `purple*`, dan `peach*` berasal dari palet lama dan dipertahankan
/// supaya layar yang belum diubah tetap jalan. Nilainya sekarang aprikot/pasir/mawar.
/// Hijau hanya dipakai untuk [income] (uang masuk).
class AppColors {
  static bool get isDark => AppTheme.isDark;

  // Surfaces & Backgrounds
  static Color get background =>
      isDark ? const Color(0xFF1E1917) : const Color(0xFFFFF6EC);
  static Color get surface =>
      isDark ? const Color(0xFF2A2320) : const Color(0xFFFFFBF5);
  static Color get surfaceDim =>
      isDark ? const Color(0xFF221C1A) : const Color(0xFFF6E8DA);
  static Color get surfaceContainerLowest =>
      isDark ? const Color(0xFF1A1513) : const Color(0xFFFFFFFF);
  static Color get surfaceContainerLow =>
      isDark ? const Color(0xFF241E1B) : const Color(0xFFFFF8F0);
  static Color get surfaceContainer =>
      isDark ? const Color(0xFF2D2623) : const Color(0xFFFFEFE0);
  static Color get surfaceContainerHigh =>
      isDark ? const Color(0xFF37302C) : const Color(0xFFFFE6D2);
  static Color get surfaceContainerHighest =>
      isDark ? const Color(0xFF423A35) : const Color(0xFFFAD9BC);

  // Border & Dividers
  static Color get borderSubtle =>
      isDark ? const Color(0xFF3A312D) : const Color(0xFFF6E3D2);
  static Color get divider =>
      isDark ? const Color(0xFF332B27) : const Color(0xFFF4E4D4);

  // Text & Content
  static Color get onSurface =>
      isDark ? const Color(0xFFF6EEE7) : const Color(0xFF3B2D28);
  static Color get onSurfaceVariant =>
      isDark ? const Color(0xFFB3A69C) : const Color(0xFF7A6A60);
  static Color get outline =>
      isDark ? const Color(0xFF85776D) : const Color(0xFF9A8A7E);
  static Color get outlineVariant =>
      isDark ? const Color(0xFF4A403A) : const Color(0xFFE0CFC0);

  // Status & Transactions
  static Color get primary =>
      isDark ? const Color(0xFFC98445) : const Color(0xFFA86536);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static Color get expense =>
      isDark ? const Color(0xFFFF8A9A) : const Color(0xFFB33F55);
  static Color get income =>
      isDark ? const Color(0xFF6FCF9B) : const Color(0xFF1A7352);

  // Category Pastel Backgrounds (nama lama; nilai aprikot/pasir/mawar)
  static Color get pastelPeach =>
      isDark ? const Color(0xFF3E2A22) : const Color(0xFFFFE3D8);
  static Color get pastelMint =>
      isDark ? const Color(0xFF3A2C20) : const Color(0xFFFFE2C2);
  static Color get pastelPurple =>
      isDark ? const Color(0xFF34292A) : const Color(0xFFFFF0DB);
  static Color get pastelOrange =>
      isDark ? const Color(0xFF3D291D) : const Color(0xFFFFE0CC);

  // Category Icon Foreground Colors
  static Color get iconPeach =>
      isDark ? const Color(0xFFFFA18E) : const Color(0xFFBE5A45);
  static Color get iconMint =>
      isDark ? const Color(0xFFE8A062) : const Color(0xFF9A6A3A);
  static Color get iconPurple =>
      isDark ? const Color(0xFFD9B08A) : const Color(0xFF8A5A35);

  // Common UI Color Adapters
  static Color get cardSurface =>
      isDark ? const Color(0xFF2A2320) : const Color(0xFFFFFBF5);
  static Color get cardSurfaceAlt =>
      isDark ? const Color(0xFF2D2623) : const Color(0xFFFFF2E6);
  static Color get chipSurface =>
      isDark ? const Color(0xFF362D28) : const Color(0xFFFFEBD9);
  static Color get peachAccentBg =>
      isDark ? const Color(0xFF33281F) : const Color(0xFFFFF1E4);
  static Color get peachAccentBorder =>
      isDark ? const Color(0xFF4A3A2F) : const Color(0xFFF6D9C4);
  static Color get mintAccentBg =>
      isDark ? const Color(0xFF3A2C20) : const Color(0xFFFFE9D0);
  static Color get mintAccentBorder =>
      isDark ? const Color(0xFF55402C) : const Color(0xFFFFD9B0);
  static Color get textMuted =>
      isDark ? const Color(0xFFB3A69C) : const Color(0xFF7A6A60);

  // Token tambahan
  static Color get mintSoft =>
      isDark ? const Color(0xFF332920) : const Color(0xFFFFEFDD);
  static Color get mintSoftBorder =>
      isDark ? const Color(0xFF4A3A2B) : const Color(0xFFFFDDB8);
  static Color get peachSoft =>
      isDark ? const Color(0xFF3A2523) : const Color(0xFFFFEAE4);
  static Color get peachSoftBorder =>
      isDark ? const Color(0xFF5A3030) : const Color(0xFFFFD0D8);
  static Color get borderStrong =>
      isDark ? const Color(0xFF4A3F39) : const Color(0xFFEBCDB5);
  static Color get trackSurface =>
      isDark ? const Color(0xFF362D28) : const Color(0xFFF3E3D2);
  static Color get peachText =>
      isDark ? const Color(0xFFE8A18F) : const Color(0xFF8E4C3B);
  static Color get textFaint =>
      isDark ? const Color(0xFF8C7F76) : const Color(0xFFA09186);

  // ---- Token baru untuk tema shiba ----

  /// Aksen utama (aprikot) untuk tombol/penanda aktif bergaya mockup, dengan teks [accentText].
  static Color get accent =>
      isDark ? const Color(0xFFE8A062) : const Color(0xFFFFC48F);
  static Color get accentSoft =>
      isDark ? const Color(0xFF4A3524) : const Color(0xFFFFE2C2);
  /// Teks/ikon di atas latar [accentSoft] (lencana, chip, pil terpilih); terang di mode gelap.
  static Color get accentOnSoft =>
      isDark ? const Color(0xFFF0B37A) : const Color(0xFF8A4B1F);
  static Color get accentText =>
      isDark ? const Color(0xFF2A1A0E) : const Color(0xFF8A4B1F);

  // Kaca (liquid glass)
  static Color get glassTop => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.10)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.64);
  static Color get glassBottom => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.04)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.36);
  static Color get glassBorder => isDark
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.14)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.78);
  static Color get glassShadow => isDark
      ? const Color(0xFF000000).withValues(alpha: 0.28)
      : const Color(0xFFAA826E).withValues(alpha: 0.18);

  // Latar halaman pastel
  static List<Color> get bgGradient => isDark
      ? const [Color(0xFF241D1A), Color(0xFF1F1916), Color(0xFF1B1513)]
      : const [Color(0xFFFFF3E4), Color(0xFFFFE9D6), Color(0xFFFFE2E0)];
  static Color get blobA =>
      isDark ? const Color(0x33C98445) : const Color(0xFFFFD9B0);
  static Color get blobB =>
      isDark ? const Color(0x22FF9FB0) : const Color(0xFFFFC9D9);
  static Color get blobC =>
      isDark ? const Color(0x1FE8A062) : const Color(0xFFFFE6B8);
}
