import 'package:flutter/foundation.dart';
import '../database/db_helper.dart';
import '../l10n/app_strings.dart';
import '../logic/daily_allowance.dart';
import '../logic/recurrence.dart';
import '../utils/budget_period.dart';
import '../utils/formatters.dart';
import 'app_lock.dart';
import 'native_bridge.dart';
import 'reminder_service.dart';

/// Menyamakan bagian di luar aplikasi (notifikasi terjadwal dan widget layar utama) dengan data
/// terbaru. Dipanggil setiap kali data berubah; panggilan yang bertumpuk digabung.
class AppSync {
  AppSync._();

  static bool _running = false;
  static bool _again = false;

  static Future<void> run() async {
    if (!NativeBridge.isAndroid) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _once();
      } while (_again);
    } catch (e) {
      debugPrint('AppSync: $e');
    } finally {
      _running = false;
    }
  }

  static Future<void> _once() async {
    final db = DbHelper.instance;
    final now = DateTime.now();
    final transactions = await db.getAllTransactions();
    final recurring = await db.getRecurring();
    final salaryDay = await db.getSalaryDay();
    final budget = await db.getMonthlyBudget();

    await ReminderService.sync(
      transactions: transactions,
      recurring: recurring,
      salaryDay: salaryDay,
      budget: budget,
    );

    final end = BudgetPeriod.current(now, salaryDay).end;
    final a = DailyAllowance.compute(
      transactions: transactions,
      budget: budget,
      salaryDay: salaryDay,
      now: now,
      reserved: Recurrence.reservedExpenses(recurring, now, end),
    );
    // Dengan kunci aktif, nominal tidak ditampilkan di layar utama kecuali diizinkan.
    final hide = AppLock.instance.enabled && await db.getSetting('widget_amounts') != 'true';
    await NativeBridge.updateWidget({
      'budget': a.budget,
      'reserved': a.reserved,
      'spentInPeriod': a.spentInPeriod,
      'spentToday': a.spentToday,
      'day': _ymd(now),
      'periodEnd': _ymd(end),
      'idr': AppFormatters.isIdr,
      'hide': hide,
      'labelSafe': AppStrings.t('safe.title'),
      'labelOverToday': AppStrings.t('safe.over_today'),
      'labelOverBudget': AppStrings.t('safe.over_budget'),
      'labelDays': AppStrings.t('safe.widget_days'),
      'labelLastDay': AppStrings.t('safe.widget_last_day'),
      'labelStale': AppStrings.t('safe.widget_stale'),
      'labelHidden': AppStrings.t('safe.widget_hidden'),
    });
  }

  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
