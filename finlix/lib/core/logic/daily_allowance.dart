import '../../models/transaction_model.dart';
import '../utils/budget_period.dart';

/// "Aman dipakai hari ini": sisa budget periode dibagi rata ke hari-hari yang tersisa.
///
/// Jatah harian dihitung dari sisa budget di awal hari, jadi angkanya tidak naik turun karena
/// belanja hari ini; belanja hari ini langsung mengurangi [leftToday].
class DailyAllowance {
  const DailyAllowance({
    required this.budget,
    required this.spentInPeriod,
    required this.spentToday,
    required this.reserved,
    required this.daysLeft,
  });

  final double budget;
  final double spentInPeriod;
  final double spentToday;

  /// Tagihan berulang yang belum jatuh tempo di periode ini.
  final double reserved;

  /// Hari tersisa termasuk hari ini (minimal 1).
  final int daysLeft;

  double get remainingBudget => budget - spentInPeriod;

  double get allowance {
    final atStartOfDay = budget - reserved - (spentInPeriod - spentToday);
    return atStartOfDay <= 0 ? 0 : atStartOfDay / daysLeft;
  }

  /// Bisa negatif bila belanja hari ini melebihi jatah.
  double get leftToday => allowance - spentToday;

  bool get budgetExceeded => remainingBudget < 0;

  static DailyAllowance compute({
    required List<TransactionModel> transactions,
    required double budget,
    required int salaryDay,
    required DateTime now,
    double reserved = 0,
  }) {
    final period = BudgetPeriod.current(now, salaryDay);
    var total = 0.0;
    var today = 0.0;
    for (final tx in transactions) {
      if (tx.type != TransactionType.expense || !period.contains(tx.date)) continue;
      total += tx.amount;
      if (tx.date.year == now.year && tx.date.month == now.month && tx.date.day == now.day) {
        today += tx.amount;
      }
    }
    return DailyAllowance(
      budget: budget,
      spentInPeriod: total,
      spentToday: today,
      reserved: reserved,
      daysLeft: daysBetween(now, period.end).clamp(1, 400),
    );
  }

  /// Selisih hari kalender (tidak terpengaruh jam atau pergantian waktu musim panas).
  static int daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day)
          .difference(DateTime.utc(from.year, from.month, from.day))
          .inDays;
}
