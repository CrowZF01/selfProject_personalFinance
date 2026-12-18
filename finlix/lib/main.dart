import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'core/database/db_helper.dart';
import 'core/l10n/app_strings.dart';
import 'widgets/glass_card.dart';
import 'core/theme/app_theme.dart';
import 'screens/main_screen.dart';

import 'core/utils/formatters.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  } else if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await AppFormatters.init();
  await AppTheme.init();
  await AppStrings.init();
  try {
    // Mode hemat baterai: matikan blur kaca agar ringan di HP kelas bawah.
    final saver = await DbHelper.instance.getSetting('battery_saver');
    GlassCard.blurEnabled = saver != 'true';
  } catch (_) {}

  runApp(const FinlixApp());
}

class FinlixApp extends StatelessWidget {
  const FinlixApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Membangun ulang seluruh aplikasi saat tema atau bahasa berganti.
    return ValueListenableBuilder<String>(
      valueListenable: AppStrings.languageNotifier,
      builder: (context, _, _) => ValueListenableBuilder<String>(
        valueListenable: AppTheme.themeNotifier,
        builder: (context, themeName, _) {
          final isDark = themeName == 'dark';
          return MaterialApp(
            title: 'FinLix',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
            home: const MainScreen(),
          );
        },
      ),
    );
  }
}
