import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../models/recurring_model.dart';
import '../../models/transaction_model.dart';
import '../database/db_helper.dart';
import '../l10n/app_strings.dart';
import '../utils/budget_period.dart';
import 'app_actions.dart';
import 'native_bridge.dart';

/// Satu notifikasi yang akan dijadwalkan.
class PlannedReminder {
  const PlannedReminder(this.id, this.at, this.titleKey, this.bodyKey, {this.args, this.payload});

  final int id;
  final DateTime at;
  final String titleKey;
  final String bodyKey;
  final Map<String, String>? args;
  final String? payload;
}

/// Notifikasi HP: pengingat mencatat, gajian, tagihan berulang, dan backup.
///
/// Semua dijadwalkan ulang setiap kali data berubah, jadi pengingat malam hari ini otomatis batal
/// bila sudah ada catatan. Memakai alarm tidak presisi: tidak butuh izin alarm khusus dan bisa
/// terlambat beberapa menit.
class ReminderService {
  ReminderService._();

  static const String enabledKey = 'notif_enabled';
  static const String hourKey = 'notif_hour';
  static const int defaultHour = 20;
  static const int _budgetId = 1900;

  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static NotificationDetails get _details => NotificationDetails(
        android: AndroidNotificationDetails(
          'finlix_reminders',
          AppStrings.t('push.channel'),
          channelDescription: AppStrings.t('push.channel_desc'),
        ),
      );

  static Future<void> init() async {
    if (!NativeBridge.isAndroid || _ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
        onDidReceiveNotificationResponse: (r) => _handle(r.payload),
      );
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _handle(launch!.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('ReminderService.init: $e');
    }
  }

  static void _handle(String? payload) {
    if (payload == AppActions.add) AppActions.pending.value = AppActions.add;
  }

  static Future<bool> isEnabled() async =>
      await DbHelper.instance.getSetting(enabledKey) == 'true';

  static Future<int> hour() async =>
      int.tryParse(await DbHelper.instance.getSetting(hourKey) ?? '') ?? defaultHour;

  /// Menyalakan notifikasi (meminta izin di Android 13+). False bila izinnya ditolak.
  static Future<bool> enable() async {
    if (!NativeBridge.isAndroid) return false;
    await init();
    try {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      if (granted == false) return false;
      await DbHelper.instance.setSetting(enabledKey, 'true');
      return true;
    } catch (e) {
      debugPrint('ReminderService.enable: $e');
      return false;
    }
  }

  static Future<void> disable() async {
    await DbHelper.instance.setSetting(enabledKey, 'false');
    if (!_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (e) {
      debugPrint('ReminderService.disable: $e');
    }
  }

  /// Menyusun daftar pengingat (murni, mudah dites).
  static List<PlannedReminder> plan({
    required DateTime now,
    required int hour,
    required int salaryDay,
    required List<TransactionModel> transactions,
    required List<RecurringModel> recurring,
    required DateTime? lastBackupAt,
  }) {
    final out = <PlannedReminder>[];
    final loggedToday = transactions.any((t) =>
        t.date.year == now.year && t.date.month == now.month && t.date.day == now.day);

    // Pengingat malam untuk 14 hari ke depan.
    for (var i = 0; i < 14; i++) {
      if (i == 0 && loggedToday) continue;
      final at = DateTime(now.year, now.month, now.day + i, hour);
      out.add(PlannedReminder(
        1000 + i,
        at,
        'push.evening_title',
        'push.evening_${1 + i % 3}',
        payload: AppActions.add,
      ));
    }

    // Dua gajian berikutnya, pukul 8 pagi.
    var period = BudgetPeriod.current(now, salaryDay);
    for (var i = 0; i < 2; i++) {
      final d = period.end;
      out.add(PlannedReminder(
        1100 + i,
        DateTime(d.year, d.month, d.day, 8),
        'push.payday_title',
        'push.payday_body',
      ));
      period = BudgetPeriod.current(d, salaryDay);
    }

    // Sehari sebelum transaksi berulang jatuh tempo, pukul 6 sore.
    var n = 0;
    for (final r in recurring) {
      if (!r.active || r.frequency == RecurringFrequency.daily || n >= 20) continue;
      final d = r.nextDate;
      out.add(PlannedReminder(
        1200 + n++,
        DateTime(d.year, d.month, d.day - 1, 18),
        'push.recurring_title',
        'push.recurring_body',
        args: {'name': r.title},
      ));
    }

    // Backup: tujuh hari setelah backup terakhir; bila sudah lewat, setiap hari Minggu.
    if (transactions.isNotEmpty) {
      final base = lastBackupAt?.add(const Duration(days: 7));
      final due = base != null && base.isAfter(now)
          ? base
          : DateTime(now.year, now.month, now.day + 7 - now.weekday % 7);
      out.add(PlannedReminder(
        1300,
        DateTime(due.year, due.month, due.day, 10),
        'push.backup_title',
        'push.backup_body',
      ));
    }

    return out.where((r) => r.at.isAfter(now.add(const Duration(minutes: 1)))).toList();
  }

  static Future<void> sync({
    required List<TransactionModel> transactions,
    required List<RecurringModel> recurring,
    required int salaryDay,
    required double budget,
  }) async {
    if (!NativeBridge.isAndroid || !_ready || !await isEnabled()) return;
    final now = DateTime.now();
    try {
      final items = plan(
        now: now,
        hour: await hour(),
        salaryDay: salaryDay,
        transactions: transactions,
        recurring: recurring,
        lastBackupAt: DateTime.tryParse(
          await DbHelper.instance.getSetting('last_backup_at') ?? '',
        ),
      );
      await _plugin.cancelAllPendingNotifications();
      for (final r in items) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: AppStrings.t(r.titleKey),
          body: AppStrings.t(r.bodyKey, args: r.args),
          // Waktu mutlak dalam UTC, jadi tidak perlu tahu nama zona waktu HP.
          scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: r.payload,
        );
      }
      await _budgetAlert(transactions, budget, salaryDay, now);
    } catch (e) {
      debugPrint('ReminderService.sync: $e');
    }
  }

  /// Peringatan budget 80% dan 100%, masing-masing sekali per periode.
  static Future<void> _budgetAlert(
    List<TransactionModel> transactions,
    double budget,
    int salaryDay,
    DateTime now,
  ) async {
    final db = DbHelper.instance;
    if (budget <= 0 || await db.getSetting('budget_alert_enabled') == 'false') return;
    final period = BudgetPeriod.current(now, salaryDay);
    final spent = transactions
        .where((t) => t.type == TransactionType.expense && period.contains(t.date))
        .fold<double>(0, (s, t) => s + t.amount);
    final level = spent > budget ? 2 : (spent >= budget * 0.8 ? 1 : 0);
    if (level == 0) return;
    final key = '${period.start.year}-${period.start.month}:';
    final last = await db.getSetting('budget_push') ?? '';
    final lastLevel = last.startsWith(key) ? int.tryParse(last.substring(key.length)) ?? 0 : 0;
    if (level <= lastLevel) return;
    await db.setSetting('budget_push', '$key$level');
    await _plugin.show(
      id: _budgetId,
      title: AppStrings.t(level == 2 ? 'push.over_title' : 'push.near_title'),
      body: AppStrings.t(level == 2 ? 'push.over_body' : 'push.near_body'),
      notificationDetails: _details,
    );
  }
}
