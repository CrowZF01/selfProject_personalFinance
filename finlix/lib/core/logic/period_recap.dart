import '../../models/transaction_model.dart';
import '../utils/budget_period.dart';

/// Ringkasan satu periode anggaran untuk layar rekap ("wrapped").
class PeriodRecap {
  const PeriodRecap({
    required this.expense,
    required this.income,
    required this.previousExpense,
    required this.categoryTotals,
    required this.dailyTotals,
    required this.daysLogged,
    required this.transactionCount,
    this.biggest,
  });

  final double expense;
  final double income;
  final double previousExpense;

  /// Pengeluaran per kategori, terbesar dulu.
  final List<MapEntry<String, double>> categoryTotals;

  /// Pengeluaran per tanggal (tanpa jam).
  final Map<DateTime, double> dailyTotals;
  final int daysLogged;
  final int transactionCount;

  /// Pengeluaran tunggal terbesar.
  final TransactionModel? biggest;

  bool get isEmpty => transactionCount == 0;
  double get saved => income - expense;

  /// Perubahan pengeluaran dibanding periode sebelumnya (persen), null bila tak ada pembanding.
  double? get changePct =>
      previousExpense <= 0 ? null : (expense - previousExpense) / previousExpense * 100;

  MapEntry<DateTime, double>? get priciestDay {
    MapEntry<DateTime, double>? best;
    for (final e in dailyTotals.entries) {
      if (best == null || e.value > best.value) best = e;
    }
    return best;
  }

  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  static Map<DateTime, double> expensesByDay(
    Iterable<TransactionModel> transactions,
    BudgetPeriod period,
  ) {
    final out = <DateTime, double>{};
    for (final tx in transactions) {
      if (tx.type != TransactionType.expense || !period.contains(tx.date)) continue;
      out.update(dayOf(tx.date), (v) => v + tx.amount, ifAbsent: () => tx.amount);
    }
    return out;
  }

  static PeriodRecap compute(
    List<TransactionModel> all,
    BudgetPeriod period,
    BudgetPeriod previous,
  ) {
    var expense = 0.0, income = 0.0, prev = 0.0;
    final cats = <String, double>{};
    final days = <DateTime>{};
    var count = 0;
    TransactionModel? biggest;
    for (final tx in all) {
      if (previous.contains(tx.date) && tx.type == TransactionType.expense) {
        prev += tx.amount;
      }
      if (!period.contains(tx.date)) continue;
      count++;
      days.add(dayOf(tx.date));
      if (tx.type == TransactionType.income) {
        income += tx.amount;
        continue;
      }
      expense += tx.amount;
      cats.update(tx.categoryId, (v) => v + tx.amount, ifAbsent: () => tx.amount);
      if (biggest == null || tx.amount > biggest.amount) biggest = tx;
    }
    return PeriodRecap(
      expense: expense,
      income: income,
      previousExpense: prev,
      categoryTotals: cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      dailyTotals: expensesByDay(all, period),
      daysLogged: days.length,
      transactionCount: count,
      biggest: biggest,
    );
  }
}
