import '../../models/transaction_model.dart';
import '../art/shiba_art.dart';
import '../utils/budget_period.dart';

/// Ekspresi shiba + kunci teks gelembung ([bubbleKey] untuk `AppStrings.t`, dengan [args]).
class ShibaMood {
  const ShibaMood(this.pose, this.bubbleKey, [this.args = const {}]);

  final ShibaPose pose;
  final String bubbleKey;
  final Map<String, String> args;
}

/// Menentukan mood shiba di Home dari kondisi keuangan saat ini.
///
/// Urutan prioritas (yang pertama cocok dipakai):
/// 1. Belum ada transaksi sama sekali -> senang menyambut.
/// 2. Pengeluaran periode berjalan melewati budget -> cemas.
/// 3. Sudah >= 80% budget -> cemas, sebut persentasenya.
/// 4. Hari ini belum mencatat -> ngantuk, mengingatkan.
/// 5. Gajian tinggal <= 3 hari -> senang, hitung mundur.
/// 6. Satu kategori >= 4 kali dalam 7 hari terakhir -> komentar ringan.
/// 7. Pengeluaran < 50% budget -> senang, memuji.
/// 8. Selain itu -> sapaan biasa.
///
/// Murni (tanpa database/UI) supaya mudah diuji.
class ShibaMoodEngine {
  static ShibaMood compute({
    required List<TransactionModel> transactions,
    required double budget,
    required int salaryDay,
    required DateTime now,
    String Function(String categoryId)? categoryName,
  }) {
    if (transactions.isEmpty) {
      return const ShibaMood(ShibaPose.peekHappy, 'mood.welcome');
    }

    final today = DateTime(now.year, now.month, now.day);
    final period = BudgetPeriod.current(now, salaryDay);

    double spent = 0;
    bool loggedToday = false;
    final weekStart = today.subtract(const Duration(days: 6));
    final Map<String, int> weekCounts = {};

    for (final tx in transactions) {
      final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (d == today) loggedToday = true;
      if (tx.type != TransactionType.expense) continue;
      if (period.contains(tx.date)) spent += tx.amount;
      if (!d.isBefore(weekStart) && !d.isAfter(today)) {
        weekCounts[tx.categoryId] = (weekCounts[tx.categoryId] ?? 0) + 1;
      }
    }

    if (budget > 0 && spent > budget) {
      return const ShibaMood(ShibaPose.peekWorried, 'mood.over');
    }
    if (budget > 0 && spent >= budget * 0.8) {
      final pct = (spent / budget * 100).floor();
      return ShibaMood(ShibaPose.peekWorried, 'mood.near', {'pct': '$pct'});
    }
    if (!loggedToday) {
      return const ShibaMood(ShibaPose.peekSleepy, 'mood.not_logged');
    }

    final streak = streakDays(transactions, now);
    if (streak >= 7) {
      return ShibaMood(ShibaPose.peekHappy, 'mood.streak', {'n': '$streak'});
    }

    if (salaryDay != 1) {
      final daysLeft = period.end.difference(today).inDays;
      if (daysLeft > 0 && daysLeft <= 3) {
        return ShibaMood(ShibaPose.peekHappy, 'mood.payday', {'n': '$daysLeft'});
      }
    }

    if (weekCounts.isNotEmpty) {
      final top = weekCounts.entries.reduce((a, b) => a.value >= b.value ? a : b);
      if (top.value >= 4) {
        final name = categoryName?.call(top.key) ?? top.key;
        return ShibaMood(ShibaPose.peek, 'mood.frequent', {
          'cat': name,
          'n': '${top.value}',
        });
      }
    }

    if (budget > 0 && spent < budget * 0.5) {
      return const ShibaMood(ShibaPose.peekHappy, 'mood.good');
    }
    return const ShibaMood(ShibaPose.peek, 'home.bubble');
  }

  /// Berapa hari berturut-turut (berakhir hari ini, atau kemarin bila hari ini belum) ada catatan.
  static int streakDays(List<TransactionModel> transactions, DateTime now) {
    final days = {
      for (final tx in transactions)
        DateTime(tx.date.year, tx.date.month, tx.date.day),
    };
    var cursor = DateTime(now.year, now.month, now.day);
    if (!days.contains(cursor)) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  /// Kunci teks acak saat shiba diketuk.
  static const List<String> tapKeys = [
    'mood.tap1',
    'mood.tap2',
    'mood.tap3',
    'mood.tap4',
    'mood.tap5',
  ];
}

/// Perbandingan pengeluaran 7 hari terakhir (termasuk hari ini) dengan 7 hari sebelumnya.
class WeeklyRecap {
  const WeeklyRecap(this.thisWeek, this.lastWeek);

  final double thisWeek;
  final double lastWeek;

  /// Selisih dalam persen terhadap minggu lalu (negatif = lebih hemat); null bila minggu lalu 0.
  double? get changePct =>
      lastWeek > 0 ? (thisWeek - lastWeek) / lastWeek * 100 : null;

  static WeeklyRecap compute(List<TransactionModel> transactions, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final thisStart = today.subtract(const Duration(days: 6));
    final lastStart = today.subtract(const Duration(days: 13));
    double thisWeek = 0;
    double lastWeek = 0;
    for (final tx in transactions) {
      if (tx.type != TransactionType.expense) continue;
      final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (d.isAfter(today)) continue;
      if (!d.isBefore(thisStart)) {
        thisWeek += tx.amount;
      } else if (!d.isBefore(lastStart)) {
        lastWeek += tx.amount;
      }
    }
    return WeeklyRecap(thisWeek, lastWeek);
  }
}
