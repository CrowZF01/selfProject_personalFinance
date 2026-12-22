import '../../models/account_model.dart';
import '../database/db_helper.dart';

/// Isi perkenalan. Nilai null/kosong berarti tidak diisi (bawaan aplikasi dipakai).
class OnboardingData {
  const OnboardingData({
    this.name = '',
    this.walletName = '',
    this.openingBalance,
    this.salaryDay,
  });

  final String name;
  final String walletName;
  final double? openingBalance;
  final int? salaryDay;
}

/// Menentukan dan mencatat apakah perkenalan sudah pernah ditampilkan.
class FirstRun {
  FirstRun._();

  static const String doneKey = 'onboarding_done';

  /// Perkenalan hanya untuk aplikasi yang benar-benar kosong. Pengguna lama (sudah punya nama,
  /// transaksi, atau saldo dompet) tidak pernah melihatnya walau penandanya belum ada.
  static bool decide({
    required String? doneFlag,
    required String? userName,
    required bool hasTransactions,
    required bool hasCustomWallet,
  }) {
    if (doneFlag == 'true') return false;
    if ((userName ?? '').trim().isNotEmpty) return false;
    return !hasTransactions && !hasCustomWallet;
  }

  static Future<bool> shouldShow() async {
    try {
      final db = DbHelper.instance;
      final accounts = await db.getAccounts();
      return decide(
        doneFlag: await db.getSetting(doneKey),
        userName: await db.getSetting('user_name'),
        hasTransactions: (await db.getAllTransactions()).isNotEmpty,
        hasCustomWallet:
            accounts.length > 1 || accounts.any((a) => a.openingBalance != 0),
      );
    } catch (_) {
      // Database bermasalah: jangan halangi pengguna masuk ke aplikasi.
      return false;
    }
  }

  static Future<void> markDone() => DbHelper.instance.setSetting(doneKey, 'true');

  static Future<void> save(OnboardingData data) async {
    final db = DbHelper.instance;
    if (data.walletName.isNotEmpty || data.openingBalance != null) {
      final id = await db.getDefaultAccountId();
      final AccountModel wallet =
          (await db.getAccounts()).firstWhere((a) => a.id == id);
      await db.updateAccount(
        wallet.copyWith(
          name: data.walletName.isEmpty ? null : data.walletName,
          openingBalance: data.openingBalance,
        ),
      );
    }
    if (data.name.isNotEmpty) await db.setSetting('user_name', data.name);
    if (data.salaryDay != null) {
      await db.setSetting('salary_day', '${data.salaryDay}');
    }
    await markDone();
  }
}
