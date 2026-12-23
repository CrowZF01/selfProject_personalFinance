import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';

/// Mencatat transaksi berulang yang jatuh tempo (saat aplikasi dibuka atau kembali aktif).
class RecurringRunner {
  RecurringRunner._();

  /// Jumlah transaksi yang baru dicatat dan belum diberitahukan ke pengguna.
  static final ValueNotifier<int> created = ValueNotifier<int>(0);

  static Future<int> run() async {
    try {
      final n = await DbHelper.instance.applyDueRecurring(DateTime.now());
      if (n > 0) created.value += n;
      return n;
    } catch (e) {
      debugPrint('RecurringRunner: $e');
      return 0;
    }
  }
}
