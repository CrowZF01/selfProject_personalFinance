import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'core/database/db_helper.dart';
import 'core/art/shiba_art.dart';
import 'core/data/default_categories.dart';
import 'core/l10n/app_strings.dart';
import 'core/services/app_actions.dart';
import 'core/services/app_lock.dart';
import 'core/services/recurring_runner.dart';
import 'core/services/reminder_service.dart';
import 'screens/lock/lock_gate.dart';
import 'widgets/glass_card.dart';
import 'widgets/paw_tap_layer.dart';
import 'core/utils/haptics.dart';
import 'core/theme/app_theme.dart';
import 'core/logic/first_run.dart';
import 'screens/startup/startup_gate.dart';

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
  await initializeDateFormatting();
  await AppStrings.init();
  // Format tanggal (nama bulan/hari) mengikuti bahasa aplikasi, juga saat bahasa diganti.
  void applyDateLocale() {
    Intl.defaultLocale = AppStrings.language == 'en' ? 'en_US' : 'id_ID';
  }

  applyDateLocale();
  AppStrings.languageNotifier.addListener(applyDateLocale);
  try {
    // Mode hemat baterai: matikan blur kaca agar ringan di HP kelas bawah.
    final saver = await DbHelper.instance.getSetting('battery_saver');
    GlassCard.blurEnabled = saver != 'true';
    Haptics.enabled =
        await DbHelper.instance.getSetting('haptics_enabled') != 'false';
    PawTapLayer.enabled =
        await DbHelper.instance.getSetting('paw_effect') != 'false';
    DefaultCategories.setCustom(await DbHelper.instance.getCustomCategories());
    ShibaArt.accessory.value =
        await DbHelper.instance.getSetting('shiba_accessory') ?? 'none';
  } catch (_) {}

  await AppLock.instance.init();
  await RecurringRunner.run();
  await ReminderService.init();
  await AppActions.init();

  final showOnboarding = await FirstRun.shouldShow();
  // Pertama kali dibuka: ikuti mode gelap HP (masih bisa diganti di perkenalan).
  if (showOnboarding &&
      await DbHelper.instance.getSetting('app_theme') == null &&
      WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark) {
    await AppTheme.setTheme('dark');
  }

  runApp(FinlixApp(showOnboarding: showOnboarding));
}

class FinlixApp extends StatelessWidget {
  const FinlixApp({super.key, this.showOnboarding = false});

  final bool showOnboarding;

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
            // Kalender, tombol OK/Batal, dll. mengikuti bahasa aplikasi.
            locale: Locale(AppStrings.language),
            supportedLocales: const [Locale('id'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            // Layar kunci dan jejak kaki shiba berada di atas semua layar & dialog.
            builder: (context, child) =>
                PawTapLayer(child: LockGate(child: child ?? const SizedBox.shrink())),
            home: StartupGate(showOnboarding: showOnboarding),
          );
        },
      ),
    );
  }
}
