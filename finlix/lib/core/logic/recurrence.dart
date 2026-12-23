import '../../models/recurring_model.dart';
import '../../models/transaction_model.dart';

/// Perhitungan jadwal transaksi berulang (murni, tanpa database).
class Recurrence {
  Recurrence._();

  /// Jatuh tempo setelah [date].
  static DateTime next(DateTime date, RecurringFrequency frequency, int anchorDay) {
    switch (frequency) {
      case RecurringFrequency.daily:
        return DateTime(date.year, date.month, date.day + 1);
      case RecurringFrequency.weekly:
        return DateTime(date.year, date.month, date.day + 7);
      case RecurringFrequency.monthly:
        return _clamped(date.year, date.month + 1, anchorDay);
      case RecurringFrequency.yearly:
        return _clamped(date.year + 1, date.month, anchorDay);
    }
  }

  static DateTime _clamped(int year, int month, int day) {
    final last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > last ? last : day);
  }

  /// Semua jatuh tempo dari [RecurringModel.nextDate] sampai [until] (inklusif, per tanggal).
  /// [limit] membatasi jumlahnya bila aplikasi lama sekali tidak dibuka.
  static List<DateTime> dueUntil(RecurringModel r, DateTime until, {int limit = 400}) {
    final last = DateTime(until.year, until.month, until.day);
    final out = <DateTime>[];
    var d = DateTime(r.nextDate.year, r.nextDate.month, r.nextDate.day);
    while (!d.isAfter(last) && out.length < limit) {
      out.add(d);
      d = next(d, r.frequency, r.anchorDay);
    }
    return out;
  }

  /// Total pengeluaran berulang yang akan jatuh tempo setelah hari ini dan sebelum [periodEnd]
  /// (eksklusif). Dipakai untuk menyisihkan uang tagihan dari "aman dipakai hari ini".
  static double reservedExpenses(
    Iterable<RecurringModel> items,
    DateTime now,
    DateTime periodEnd,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    var total = 0.0;
    for (final r in items) {
      if (!r.active || r.type != TransactionType.expense) continue;
      final lastDay = DateTime(periodEnd.year, periodEnd.month, periodEnd.day - 1);
      total += dueUntil(r, lastDay).where((d) => d.isAfter(today)).length * r.amount;
    }
    return total;
  }
}
