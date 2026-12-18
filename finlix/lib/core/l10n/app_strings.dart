import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';

/// Teks aplikasi dua bahasa (Indonesia `id` dan Inggris `en`).
///
/// Pemakaian di layar: `AppStrings.t('nav.home')`, atau dengan parameter:
/// `AppStrings.t('home.spent_today', args: {'amount': 'Rp 52.000'})`.
///
/// - Bahasa bawaan: Indonesia. Disimpan di tabel `settings` (kunci `app_language`).
/// - Kunci yang tidak ditemukan di bahasa aktif jatuh ke Indonesia, lalu ke nama kunci itu sendiri
///   (supaya teks yang lupa diterjemahkan kelihatan jelas, tidak membuat aplikasi crash).
/// - Nama kategori memakai kunci `cat.<id>`; ID di database tidak pernah berubah.
class AppStrings {
  static const String settingKey = 'app_language';
  static const List<String> supported = ['id', 'en'];

  static final ValueNotifier<String> languageNotifier = ValueNotifier<String>('id');

  static String get language => languageNotifier.value;

  static Future<void> init() async {
    try {
      final saved = await DbHelper.instance.getSetting(settingKey);
      if (saved != null && supported.contains(saved)) {
        languageNotifier.value = saved;
      }
    } catch (_) {}
  }

  static Future<void> setLanguage(String code) async {
    if (!supported.contains(code)) return;
    languageNotifier.value = code;
    await DbHelper.instance.setSetting(settingKey, code);
  }

  static String t(String key, {Map<String, String>? args}) {
    var text = _table(language)[key] ?? _id[key] ?? key;
    if (args != null) {
      args.forEach((k, v) => text = text.replaceAll('{$k}', v));
    }
    return text;
  }

  /// Nama kategori bawaan menurut bahasa aktif; [fallback] dipakai untuk kategori yang belum punya terjemahan.
  static String category(String categoryId, {String? fallback}) {
    final key = 'cat.$categoryId';
    final table = _table(language);
    return table[key] ?? _id[key] ?? fallback ?? categoryId;
  }

  static Map<String, String> _table(String code) => code == 'en' ? _en : _id;

  /// Dipakai tes untuk memastikan kedua bahasa punya kunci yang sama.
  @visibleForTesting
  static Set<String> get idKeys => _id.keys.toSet();
  @visibleForTesting
  static Set<String> get enKeys => _en.keys.toSet();

  static const Map<String, String> _id = {
    // Navigasi
    'nav.home': 'Home',
    'nav.analytics': 'Analitik',
    'nav.add': 'Tambah',
    'nav.pots': 'Pot',
    'nav.profile': 'Profil',
    // Umum
    'common.save': 'Simpan',
    'common.cancel': 'Batal',
    'common.delete': 'Hapus',
    'common.edit': 'Ubah',
    'common.all': 'Semua',
    'common.income': 'Pemasukan',
    'common.expense': 'Pengeluaran',
    'common.in': 'Masuk',
    'common.out': 'Keluar',
    'common.today': 'Hari ini',
    'common.language': 'Bahasa',
    // Home
    'home.greeting': 'Halo! Sudah catat hari ini?',
    'home.bubble': 'Yuk, catat pengeluaranmu!',
    'home.total_balance': 'Total Saldo',
    'home.wallet_count': '{n} dompet',
    'home.empty_title': 'Belum ada catatan',
    'home.empty_body': 'Catat transaksi pertamamu, shiba menunggu!',
    'home.balance': 'Selisih',
    'common.other': 'Lainnya',
    // Catat transaksi
    'add.title': 'Catat Transaksi',
    'add.how_much': 'Berapa nih?',
    'add.amount': 'Nominal',
    'add.wallet': 'Dompet',
    'add.save': 'Simpan Transaksi',
    'add.note_hint': 'ketuk untuk ubah catatan',
    'add.expense': 'Pengeluaran',
    'add.income': 'Pemasukan',
    'add.edit_title': 'Ubah Transaksi',
    'add.category': 'Pilih kategori',
    'add.update': 'Perbarui Transaksi',
    'add.note_title': 'Ubah catatan',
    'add.note_field': 'Tulis keterangan...',
    'add.invalid_amount': 'Masukkan nominal uang yang valid',
    'add.saved': 'Transaksi berhasil disimpan!',
    'add.updated': 'Transaksi berhasil diperbarui!',
    'add.save_failed': 'Gagal menyimpan: {e}',
    'common.yesterday': 'Kemarin',
    // Analitik
    'analytics.title': 'Analitik',
    'analytics.total_out': 'Total keluar',
    'analytics.biggest': 'Terbesar',
    'analytics.weekly': 'Pengeluaran minggu ini',
    'analytics.daily_avg': 'Rata-rata harian',
    'analytics.top_day': 'Hari terboros',
    'analytics.breakdown': 'Rincian Kategori',
    'analytics.n_cat': '{n} kategori',
    'analytics.n_tx': '{n} transaksi',
    'analytics.empty_title': 'Belum ada pengeluaran bulan ini',
    'analytics.empty_body': 'Transaksi yang kamu catat lewat tombol (+) akan muncul di sini sebagai grafik.',
    'analytics.insight_title': 'Kata Shiba',
    'analytics.top_cat': 'Terbesar',
    'analytics.insight_top': '{cat} jadi pengeluaran terbesarmu bulan ini: {amount} ({pct}% dari total).',
    'analytics.insight_none': 'Belum ada pengeluaran tercatat bulan ini.',
    'analytics.spending_breakdown': 'RINCIAN PENGELUARAN',
    'analytics.donut': 'Donat',
    'analytics.weekly_tab': 'Mingguan',
    'analytics.total_month': 'TOTAL KELUAR BULAN INI',
    'analytics.week': 'Minggu',
    'analytics.peak': 'Puncak',
    // Pot
    'pots.title': 'Pot Tabungan',
    'pots.total_saved': 'Total tertabung',
    'pots.reached': 'Tercapai!',
    // Profil
    'profile.streak': 'Streak catat {n} hari',
    'profile.transactions': 'Transaksi',
    'profile.wallets': 'Dompet',
    'profile.pots': 'Pot',
    'profile.backup_now': 'Backup sekarang',
    'profile.currency': 'Mata uang',
    'profile.salary_day': 'Tanggal gajian',
    'profile.notifications': 'Notifikasi',
    // Dompet
    'wallets.title': 'Dompet',
    'wallets.total': 'Total saldo semua dompet',
    'wallets.quick_transfer': 'Transfer cepat',
    'wallets.transfer': 'Transfer',
    // Kategori bawaan
    'cat.cat_coffee': 'Kopi',
    'cat.cat_food': 'Makan',
    'cat.cat_groceries': 'Belanja Dapur',
    'cat.cat_transport': 'Transport',
    'cat.cat_bills': 'Tagihan',
    'cat.cat_shopping': 'Belanja',
    'cat.cat_entertainment': 'Hiburan',
    'cat.cat_savings': 'Tabungan',
    'cat.cat_salary': 'Gaji',
    'cat.cat_freelance': 'Freelance',
    'cat.cat_investment': 'Investasi',
    'cat.cat_gift': 'Hadiah',
  };

  static const Map<String, String> _en = {
    'nav.home': 'Home',
    'nav.analytics': 'Analytics',
    'nav.add': 'Add',
    'nav.pots': 'Pots',
    'nav.profile': 'Profile',
    'common.save': 'Save',
    'common.cancel': 'Cancel',
    'common.delete': 'Delete',
    'common.edit': 'Edit',
    'common.all': 'All',
    'common.income': 'Income',
    'common.expense': 'Expense',
    'common.in': 'In',
    'common.out': 'Out',
    'common.today': 'Today',
    'common.language': 'Language',
    'home.greeting': 'Hi! Logged anything today?',
    'home.bubble': 'Let\'s log your spending!',
    'home.total_balance': 'Total Balance',
    'home.wallet_count': '{n} wallets',
    'home.empty_title': 'Nothing logged yet',
    'home.empty_body': 'Add your first transaction, the shiba is waiting!',
    'home.balance': 'Net',
    'common.other': 'Other',
    'add.title': 'Add Transaction',
    'add.how_much': 'How much?',
    'add.amount': 'Amount',
    'add.wallet': 'Wallet',
    'add.save': 'Save Transaction',
    'add.note_hint': 'tap to edit note',
    'add.expense': 'Expense',
    'add.income': 'Income',
    'add.edit_title': 'Edit Transaction',
    'add.category': 'Select category',
    'add.update': 'Update Transaction',
    'add.note_title': 'Edit note',
    'add.note_field': 'Enter description...',
    'add.invalid_amount': 'Enter a valid amount',
    'add.saved': 'Transaction saved!',
    'add.updated': 'Transaction updated!',
    'add.save_failed': 'Failed to save: {e}',
    'common.yesterday': 'Yesterday',
    'analytics.title': 'Analytics',
    'analytics.total_out': 'Total spent',
    'analytics.biggest': 'Biggest',
    'analytics.weekly': 'Spending this week',
    'analytics.daily_avg': 'Daily average',
    'analytics.top_day': 'Priciest day',
    'analytics.breakdown': 'Category Breakdown',
    'analytics.n_cat': '{n} categories',
    'analytics.n_tx': '{n} transactions',
    'analytics.empty_title': 'No expenses this month',
    'analytics.empty_body': 'Transactions you add with the (+) button will appear here as charts.',
    'analytics.insight_title': 'Shiba says',
    'analytics.top_cat': 'Top',
    'analytics.insight_top': '{cat} is your biggest expense this month: {amount} ({pct}% of total).',
    'analytics.insight_none': 'No expenses recorded this month yet.',
    'analytics.spending_breakdown': 'SPENDING BREAKDOWN',
    'analytics.donut': 'Donut',
    'analytics.weekly_tab': 'Weekly',
    'analytics.total_month': 'TOTAL SPENT THIS MONTH',
    'analytics.week': 'Week',
    'analytics.peak': 'Peak',
    'pots.title': 'Savings Pots',
    'pots.total_saved': 'Total saved',
    'pots.reached': 'Reached!',
    'profile.streak': '{n}-day logging streak',
    'profile.transactions': 'Transactions',
    'profile.wallets': 'Wallets',
    'profile.pots': 'Pots',
    'profile.backup_now': 'Back up now',
    'profile.currency': 'Currency',
    'profile.salary_day': 'Payday',
    'profile.notifications': 'Notifications',
    'wallets.title': 'Wallets',
    'wallets.total': 'Total balance across wallets',
    'wallets.quick_transfer': 'Quick transfer',
    'wallets.transfer': 'Transfer',
    'cat.cat_coffee': 'Coffee',
    'cat.cat_food': 'Food',
    'cat.cat_groceries': 'Groceries',
    'cat.cat_transport': 'Transport',
    'cat.cat_bills': 'Bills',
    'cat.cat_shopping': 'Shopping',
    'cat.cat_entertainment': 'Entertainment',
    'cat.cat_savings': 'Savings',
    'cat.cat_salary': 'Salary',
    'cat.cat_freelance': 'Freelance',
    'cat.cat_investment': 'Investment',
    'cat.cat_gift': 'Gift',
  };
}
