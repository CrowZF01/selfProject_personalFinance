import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import 'app_colors.dart';

/// Transisi halaman: memudar sambil sedikit bergeser (Material 3), dipakai di semua platform.
const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
    TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
    TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
    TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
  },
);

class AppTheme {
  /// Keluarga font (file ada di `assets/fonts/`, lihat `pubspec.yaml`).
  static const String fontFamily = 'PlusJakartaSans';

  static final ValueNotifier<String> themeNotifier =
      ValueNotifier<String>('warm_peach');

  static bool get isDark => themeNotifier.value == 'dark';

  static Future<void> init() async {
    try {
      final saved = await DbHelper.instance.getSetting('app_theme');
      if (saved != null && saved.isNotEmpty) {
        themeNotifier.value = saved;
      }
    } catch (_) {}
  }

  static Future<void> setTheme(String theme) async {
    themeNotifier.value = theme;
    await DbHelper.instance.setSetting('app_theme', theme);
  }

  static ThemeData get lightTheme {
    return _decorate(ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      pageTransitionsTheme: _pageTransitions,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.pastelMint,
        onPrimaryContainer: AppColors.accentText,
        secondary: AppColors.iconPurple,
        onSecondary: Colors.white,
        secondaryContainer: AppColors.pastelPurple,
        onSecondaryContainer: AppColors.iconPurple,
        tertiary: AppColors.expense,
        onTertiary: Colors.white,
        tertiaryContainer: AppColors.pastelPeach,
        onTertiaryContainer: AppColors.expense,
        error: AppColors.expense,
        onError: Colors.white,
        errorContainer: AppColors.pastelPeach,
        onErrorContainer: AppColors.expense,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.borderSubtle, width: 1.2),
        ),
      ),
    ), dark: false);
  }

  /// Mode gelap: shiba black and tan (arang hangat + aksen cokelat muda).
  static ThemeData get darkTheme {
    return _decorate(ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      pageTransitionsTheme: _pageTransitions,
      scaffoldBackgroundColor: const Color(0xFF1E1917),
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFFC98445),
        onPrimary: Colors.white,
        primaryContainer: Color(0xFF3A2C20),
        onPrimaryContainer: Color(0xFFFFD9B0),
        secondary: Color(0xFFD9B08A),
        onSecondary: Color(0xFF2A1A0E),
        secondaryContainer: Color(0xFF34292A),
        onSecondaryContainer: Color(0xFFF0D9C2),
        tertiary: Color(0xFFFF8A9A),
        onTertiary: Colors.white,
        tertiaryContainer: Color(0xFF4A2326),
        onTertiaryContainer: Color(0xFFFFC2CB),
        error: Color(0xFFFF8A9A),
        onError: Colors.white,
        errorContainer: Color(0xFF4A2326),
        onErrorContainer: Color(0xFFFFC2CB),
        surface: Color(0xFF2A2320),
        onSurface: Color(0xFFF6EEE7),
        onSurfaceVariant: Color(0xFFB3A69C),
        outline: Color(0xFF85776D),
        outlineVariant: Color(0xFF4A403A),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E1917),
        foregroundColor: Color(0xFFF6EEE7),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF241E1B),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF3A312D), width: 1.2),
        ),
      ),
    ), dark: true);
  }

  /// Gaya bersama dialog, sheet, kolom isian, tombol, dan pemilih tanggal agar selaras
  /// dengan tema shiba (dialog/modal lama otomatis ikut tanpa diubah satu per satu).
  static ThemeData _decorate(ThemeData t, {required bool dark}) {
    final Color surface = dark ? const Color(0xFF2A2320) : const Color(0xFFFFF8EE);
    final Color border = dark ? const Color(0xFF4A3F39) : const Color(0xFFEBCDB5);
    final Color accent = dark ? const Color(0xFFE8A062) : const Color(0xFFC98445);
    final Color primary = dark ? const Color(0xFFC98445) : const Color(0xFFA86536);
    final shape16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

    OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );

    return t.copyWith(
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF241E1B) : Colors.white.withValues(alpha: 0.7),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: field(border),
        enabledBorder: field(border),
        focusedBorder: field(accent, 1.6),
        errorBorder: field(const Color(0xFFB33F55)),
        focusedErrorBorder: field(const Color(0xFFB33F55), 1.6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: shape16,
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          shape: shape16,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? const Color(0xFFF6EEE7) : const Color(0xFF4A3A3C),
          side: BorderSide(color: border),
          shape: shape16,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape16,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        headerBackgroundColor: primary,
        headerForegroundColor: Colors.white,
      ),
    );
  }
}
