import 'package:intl/intl.dart';

/// Periode anggaran yang dimulai pada tanggal gajian.
///
/// Contoh: tanggal gajian 25 -> periode "Nov" berjalan 25 Nov s/d 24 Des.
/// Jika tanggal gajian lebih besar dari jumlah hari dalam bulan (mis. 30 di
/// Februari), tanggal mulai otomatis disesuaikan ke hari terakhir bulan itu.
/// Tanggal gajian 1 sama dengan bulan kalender biasa.
class BudgetPeriod {
  /// Awal periode (inklusif, pukul 00:00).
  final DateTime start;

  /// Akhir periode (eksklusif, = awal periode berikutnya).
  final DateTime end;

  const BudgetPeriod._(this.start, this.end);

  static DateTime _startOf(int year, int month, int salaryDay) {
    final lastDay = DateTime(year, month + 1, 0).day;
    final int day = salaryDay.clamp(1, 31);
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  /// Periode yang DIMULAI pada bulan [month] tahun [year].
  static BudgetPeriod forMonth(int year, int month, int salaryDay) {
    return BudgetPeriod._(
      _startOf(year, month, salaryDay),
      _startOf(year, month + 1, salaryDay),
    );
  }

  /// Periode yang sedang berjalan pada tanggal [now].
  static BudgetPeriod current(DateTime now, int salaryDay) {
    final today = DateTime(now.year, now.month, now.day);
    final thisStart = _startOf(now.year, now.month, salaryDay);
    return today.isBefore(thisStart)
        ? forMonth(now.year, now.month - 1, salaryDay)
        : forMonth(now.year, now.month, salaryDay);
  }

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);

  /// Hari terakhir periode (inklusif).
  DateTime get lastDay => DateTime(end.year, end.month, end.day - 1);

  /// Jumlah hari dalam periode.
  int get totalDays => end.difference(start).inDays;

  /// Contoh: "25 Nov - 24 Des 2026".
  String label() {
    return '${DateFormat('d MMM').format(start)} - ${DateFormat('d MMM yyyy').format(lastDay)}';
  }
}
