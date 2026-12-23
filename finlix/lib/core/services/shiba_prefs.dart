import 'package:flutter/foundation.dart';
import '../art/shiba_art.dart';
import '../database/db_helper.dart';
import '../l10n/app_strings.dart';
import '../logic/shiba_day.dart';

/// Nama shiba, setelannya, ulang tahun pemilik, dan hari spesial yang sedang berlangsung.
class ShibaPrefs {
  ShibaPrefs._();

  static const String nameKey = 'shiba_name';
  static const String birthdayKey = 'user_birthday'; // 'MM-dd'
  static const String outfitKey = 'shiba_outfit';
  static const int maxNameLength = 16;

  static final ValueNotifier<Holiday?> holiday = ValueNotifier<Holiday?>(null);
  static String? _birthday;

  static String? get birthday => _birthday;

  /// Dipanggil saat aplikasi dibuka dan setelah data diganti (pulihkan/hapus semua).
  static Future<void> load() async {
    final db = DbHelper.instance;
    AppStrings.shibaName.value = await db.getSetting(nameKey) ?? '';
    final outfit = await db.getSetting(outfitKey);
    ShibaArt.outfit.value = outfit != null
        ? ShibaOutfit.decode(outfit)
        // Pilihan dari versi sebelum halaman shiba.
        : ShibaOutfit.fromOldAccessory(await db.getSetting('shiba_accessory') ?? '');
    final saved = await db.getSetting(birthdayKey) ?? '';
    _birthday = saved.isEmpty ? null : saved;
    refreshDay();
  }

  /// Memeriksa ulang hari spesial; panggil juga saat aplikasi kembali aktif.
  static void refreshDay([DateTime? now]) {
    holiday.value = Holiday.forDate(now ?? DateTime.now(), birthday: _birthday);
    ShibaArt.special.value = holiday.value?.accessory;
  }

  static Future<void> saveOutfit(ShibaOutfit outfit) async {
    await DbHelper.instance.setSetting(outfitKey, outfit.encode());
    ShibaArt.outfit.value = outfit;
  }

  static Future<void> save({required String name, required String? birthday}) async {
    final trimmed = name.trim();
    await DbHelper.instance.setSetting(nameKey, trimmed);
    await DbHelper.instance.setSetting(birthdayKey, birthday ?? '');
    AppStrings.shibaName.value = trimmed;
    _birthday = birthday;
    refreshDay();
  }
}
