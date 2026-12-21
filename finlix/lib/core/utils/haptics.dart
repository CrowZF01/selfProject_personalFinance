import 'package:flutter/services.dart';

/// Getaran halus yang mengikuti pengaturan "Sentuhan Haptik" di Profil (setting `haptics_enabled`).
/// Di web tidak berefek apa-apa.
class Haptics {
  static bool enabled = true;

  /// Ketukan ringan (tombol keypad, pilih kategori).
  static void tap() {
    if (enabled) HapticFeedback.selectionClick();
  }

  /// Sentuhan sedang (mengetuk shiba, transaksi cepat).
  static void light() {
    if (enabled) HapticFeedback.lightImpact();
  }

  /// Berhasil (transaksi tersimpan, pot bertambah).
  static void success() {
    if (enabled) HapticFeedback.mediumImpact();
  }
}
