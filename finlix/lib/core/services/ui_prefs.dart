import '../../widgets/glass_card.dart';
import '../../widgets/paw_tap_layer.dart';
import '../database/db_helper.dart';
import '../utils/haptics.dart';

/// Sakelar tampilan yang disimpan di pengaturan: hemat baterai, efek jejak kaki, dan getaran.
class UiPrefs {
  UiPrefs._();

  /// Dipanggil saat aplikasi dibuka dan setelah data diganti (pulihkan/hapus semua), supaya sakelar
  /// di Profil selalu sama dengan yang tersimpan.
  static Future<void> load() async {
    final db = DbHelper.instance;
    // Mode hemat baterai: matikan blur kaca agar ringan di HP kelas bawah.
    GlassCard.blurEnabled = await db.getSetting('battery_saver') != 'true';
    Haptics.enabled = await db.getSetting('haptics_enabled') != 'false';
    PawTapLayer.enabled = await db.getSetting('paw_effect') != 'false';
  }
}
