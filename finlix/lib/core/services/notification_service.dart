import 'package:flutter/material.dart';
import '../../models/notification_model.dart';
import '../../models/transaction_model.dart';
import '../database/db_helper.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../utils/budget_period.dart';
import '../utils/formatters.dart';
import 'app_sync.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._init();

  NotificationService._init();

  /// Reactive notifier for unread notification count across app headers
  final ValueNotifier<int> unreadCountNotifier = ValueNotifier<int>(0);

  /// Cached list of current notifications
  List<NotificationItem> _currentNotifications = [];

  List<NotificationItem> get currentNotifications => _currentNotifications;

  /// Generate smart notifications from real SQLite data
  Future<List<NotificationItem>> getNotifications() async {
    try {
      final now = DateTime.now();

      // Fetch dependencies in parallel
      final results = await Future.wait([
        DbHelper.instance.getAllTransactions(),
        DbHelper.instance.getAllSavingsGoals(),
        DbHelper.instance.getMonthlyBudget(),
        DbHelper.instance.getUserProfile(),
        DbHelper.instance.getSetting('read_notifications'),
        DbHelper.instance.getSetting('cleared_notifications'),
        DbHelper.instance.getSetting('last_backup_at'),
      ]);

      final transactions = results[0] as List<TransactionModel>;
      final savingsGoals = results[1] as dynamic; // List<SavingsGoalModel>
      final monthlyBudget = results[2] as double;
      final profile = results[3] as Map<String, String>;
      final readStr = (results[4] as String?) ?? '';
      final clearedStr = (results[5] as String?) ?? '';
      final lastBackupAt = DateTime.tryParse((results[6] as String?) ?? '');

      final readIds = readStr.split(',').where((s) => s.isNotEmpty).toSet();
      final clearedIds = clearedStr.split(',').where((s) => s.isNotEmpty).toSet();

      final List<NotificationItem> items = [];

      // 1. Filter current month transactions
      final salaryDay = int.tryParse(profile['salary_day'] ?? '25') ?? 25;
      final period = BudgetPeriod.current(now, salaryDay);
      final periodKey = '${period.start.year}_${period.start.month}';
      final monthTransactions =
          transactions.where((t) => period.contains(t.date)).toList();

      final totalMonthExpenses = monthTransactions
          .where((t) => t.type == TransactionType.expense)
          .fold<double>(0.0, (sum, t) => sum + t.amount);

      final isBudgetAlertEnabled = profile['budget_alert_enabled'] != 'false';

      // ----------------------------------------------------
      // A. BUDGET ALERTS (Overbudget & 80%+ Warning)
      // ----------------------------------------------------
      if (isBudgetAlertEnabled && monthlyBudget > 0 && totalMonthExpenses > 0) {
        final ratio = totalMonthExpenses / monthlyBudget;

        if (ratio >= 1.0) {
          final id = 'budget_over_$periodKey';
          items.add(NotificationItem(
            id: id,
            title: AppStrings.pick('Budget terlampaui 🚨', 'Over budget 🚨'),
            message:
                AppStrings.pick('Pengeluaran periode ini ${AppFormatters.formatCurrency(totalMonthExpenses)}, melebihi budget ${AppFormatters.formatCurrency(monthlyBudget)}.', 'You have spent ${AppFormatters.formatCurrency(totalMonthExpenses)} of a ${AppFormatters.formatCurrency(monthlyBudget)} budget.'),
            type: NotificationType.budgetAlert,
            timestamp: now,
            actionTab: 1, // Analytics
            actionLabel: AppStrings.pick('Lihat Analitik', 'See analytics'),
            icon: Icons.warning_rounded,
            iconColor: AppColors.expense,
            backgroundColor: const Color(0xFFFFECE5),
            categoryTag: 'Anggaran',
          ));
        } else if (ratio >= 0.8) {
          final id = 'budget_near_$periodKey';
          final sisa = monthlyBudget - totalMonthExpenses;
          items.add(NotificationItem(
            id: id,
            title: AppStrings.pick('Mendekati batas budget', 'Close to your budget'),
            message:
                AppStrings.pick('Sudah terpakai ${(ratio * 100).toStringAsFixed(0)}%. Sisa ${AppFormatters.formatCurrency(sisa)}.', 'You have used ${(ratio * 100).toStringAsFixed(0)}%. ${AppFormatters.formatCurrency(sisa)} is left.'),
            type: NotificationType.budgetAlert,
            timestamp: now,
            actionTab: 1, // Analytics
            actionLabel: AppStrings.pick('Lihat Analitik', 'See analytics'),
            icon: Icons.report_problem_outlined,
            iconColor: const Color(0xFFD97706), // Amber
            backgroundColor: const Color(0xFFFFF4E5),
            categoryTag: 'Anggaran',
          ));
        }
      }

      // ----------------------------------------------------
      // B. POTS & SAVINGS MILESTONES
      // ----------------------------------------------------
      for (final goal in savingsGoals) {
        final target = goal.targetAmount as double;
        final current = goal.currentAmount as double;
        final isCompleted = goal.isCompleted as bool;
        final progress = goal.progressPercent as double;
        final title = goal.title as String;
        final goalId = goal.id.toString();

        if (isCompleted || current >= target) {
          final id = 'pot_done_$goalId';
          items.add(NotificationItem(
            id: id,
            title: AppStrings.pick('Target pot tercapai! 🎉', 'Pot goal reached! 🎉'),
            message:
                AppStrings.pick('"$title" sudah mencapai target ${AppFormatters.formatCurrency(target)}.', '"$title" has reached its ${AppFormatters.formatCurrency(target)} target.'),
            type: NotificationType.potMilestone,
            timestamp: now,
            actionTab: 2, // Pots
            actionLabel: AppStrings.pick('Buka Pot', 'Open pots'),
            icon: Icons.celebration_rounded,
            iconColor: AppColors.primary,
            backgroundColor: const Color(0xFFD4EFE1),
            categoryTag: 'Tabungan',
          ));
        } else if (progress >= 50) {
          final id = 'pot_half_$goalId';
          items.add(NotificationItem(
            id: id,
            title: AppStrings.pick('Sudah lewat separuh 🎯', 'Past the halfway mark 🎯'),
            message:
                AppStrings.pick('"$title" sudah ${progress.toStringAsFixed(0)}% (${AppFormatters.formatCurrency(current)}).', '"$title" is at ${progress.toStringAsFixed(0)}% (${AppFormatters.formatCurrency(current)}).'),
            type: NotificationType.potMilestone,
            timestamp: now,
            actionTab: 2, // Pots
            actionLabel: AppStrings.pick('Top-up', 'Top up'),
            icon: Icons.flag_rounded,
            iconColor: AppColors.primary,
            backgroundColor: const Color(0xFFD4EFE1),
            categoryTag: 'Tabungan',
          ));
        }
      }

      // ----------------------------------------------------
      // C. PAYDAY REMINDER
      // ----------------------------------------------------
      final lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
      final effectiveSalaryDay =
          salaryDay > lastDayOfMonth ? lastDayOfMonth : salaryDay;
      if (now.day == effectiveSalaryDay) {
        final id = 'payday_today_${now.year}_${now.month}_${now.day}';
        items.add(NotificationItem(
          id: id,
          title: AppStrings.pick('Hari gajian! 💰', 'Payday! 💰'),
          message:
              AppStrings.pick('Waktu yang pas untuk mengisi pot sebelum belanja.', 'Good time to fill your pots before spending.'),
          type: NotificationType.paydayReminder,
          timestamp: now,
          actionTab: 2, // Pots
          actionLabel: AppStrings.pick('Isi Pot', 'Fill pots'),
          icon: Icons.account_balance_wallet_rounded,
          iconColor: AppColors.primary,
          backgroundColor: const Color(0xFFD4EFE1),
          categoryTag: 'Pengingat',
        ));
      } else if (now.day == effectiveSalaryDay - 1 ||
          (salaryDay == 1 && now.day == lastDayOfMonth)) {
        final id = 'payday_eve_${now.year}_${now.month}_${now.day}';
        items.add(NotificationItem(
          id: id,
          title: AppStrings.pick('Besok gajian 🗓️', 'Payday is tomorrow 🗓️'),
          message:
              AppStrings.pick('Periode budget baru dimulai besok.', 'Your new budget period starts tomorrow.'),
          type: NotificationType.paydayReminder,
          timestamp: now,
          actionTab: 0, // Home
          actionLabel: AppStrings.pick('Buka Home', 'Open Home'),
          icon: Icons.event_available_rounded,
          iconColor: const Color(0xFF59579A),
          backgroundColor: const Color(0xFFE4E0FF),
          categoryTag: 'Pengingat',
        ));
      }

      // ----------------------------------------------------
      // D. DAILY LOGGING REMINDER (If today has no records)
      // ----------------------------------------------------
      final todayTransactions = transactions.where((t) {
        return t.date.year == now.year &&
            t.date.month == now.month &&
            t.date.day == now.day;
      }).toList();

      if (todayTransactions.isEmpty) {
        final id = 'daily_log_${now.year}_${now.month}_${now.day}';
        items.add(NotificationItem(
          id: id,
          title: AppStrings.pick('Belum ada catatan hari ini ✍️', 'Nothing logged today ✍️'),
          message:
              AppStrings.pick('Luangkan beberapa detik untuk mencatat pengeluaranmu.', 'Take a few seconds to log what you spent.'),
          type: NotificationType.dailyReminder,
          timestamp: now,
          actionTab: 0, // Home
          actionLabel: AppStrings.pick('Buka Home', 'Open Home'),
          icon: Icons.edit_calendar_rounded,
          iconColor: const Color(0xFF59579A),
          backgroundColor: const Color(0xFFE4E0FF),
          categoryTag: 'Pengingat',
        ));
      }

      // ----------------------------------------------------
      // E. TOP SPENDING INSIGHT
      // ----------------------------------------------------
      if (totalMonthExpenses > 0) {
        // Group by category
        final Map<String, double> categorySums = {};
        for (final t in monthTransactions) {
          if (t.type == TransactionType.expense) {
            categorySums[t.categoryId] =
                (categorySums[t.categoryId] ?? 0.0) + t.amount;
          }
        }

        if (categorySums.isNotEmpty) {
          var topCategoryId = categorySums.keys.first;
          var topAmount = categorySums[topCategoryId]!;

          for (final entry in categorySums.entries) {
            if (entry.value > topAmount) {
              topCategoryId = entry.key;
              topAmount = entry.value;
            }
          }

          final catName = AppStrings.category(topCategoryId);
          final percent = (topAmount / totalMonthExpenses * 100).toStringAsFixed(0);

          final id = 'top_cat_$periodKey';
          items.add(NotificationItem(
            id: id,
            title: AppStrings.pick('Pengeluaran terbesar 💡', 'Where most of it goes 💡'),
            message:
                AppStrings.pick('$catName memakan $percent% (${AppFormatters.formatCurrency(topAmount)}) dari pengeluaran periode ini.', '$catName makes up $percent% (${AppFormatters.formatCurrency(topAmount)}) of this period.'),
            type: NotificationType.smartInsight,
            timestamp: now,
            actionTab: 1, // Analytics
            actionLabel: AppStrings.pick('Lihat Analitik', 'See analytics'),
            icon: Icons.lightbulb_outline_rounded,
            iconColor: const Color(0xFFD97706),
            backgroundColor: const Color(0xFFFFF4E5),
            categoryTag: 'Wawasan',
          ));
        }
      }

      // ----------------------------------------------------
      // F. BACKUP REMINDER (belum pernah / > 7 hari)
      // ----------------------------------------------------
      final daysSinceBackup =
          lastBackupAt == null ? null : now.difference(lastBackupAt).inDays;
      if (transactions.isNotEmpty &&
          (daysSinceBackup == null || daysSinceBackup >= 7)) {
        final id = 'backup_reminder_${now.year}_${now.month}_${now.day}';
        items.add(NotificationItem(
          id: id,
          title: AppStrings.pick('Saatnya backup 💾', 'Time for a backup 💾'),
          message: daysSinceBackup == null
              ? AppStrings.pick('Kamu belum pernah menyimpan backup. Simpan satu supaya aman bila HP rusak atau hilang.', 'You have never saved a backup. Save one in case the phone breaks or gets lost.')
              : AppStrings.pick('Backup terakhir $daysSinceBackup hari lalu.', 'Your last backup was $daysSinceBackup days ago.'),
          type: NotificationType.dailyReminder,
          timestamp: now,
          actionTab: 3, // Profile
          actionLabel: AppStrings.pick('Buka Profil', 'Open profile'),
          icon: Icons.save_alt_rounded,
          iconColor: const Color(0xFF59579A),
          backgroundColor: const Color(0xFFE4E0FF),
          categoryTag: 'Pengingat',
        ));
      }

      // ----------------------------------------------------
      // Filter cleared and map isRead
      // ----------------------------------------------------
      final activeList = items.where((it) => !clearedIds.contains(it.id)).map((it) {
        return it.copyWith(isRead: readIds.contains(it.id));
      }).toList();

      // Sort: Unread first, then by priority / order
      activeList.sort((a, b) {
        if (!a.isRead && b.isRead) return -1;
        if (a.isRead && !b.isRead) return 1;
        return 0;
      });

      _currentNotifications = activeList;

      // Update reactive unread count
      final unreadCount = activeList.where((n) => !n.isRead).length;
      unreadCountNotifier.value = unreadCount;

      return activeList;
    } catch (e) {
      debugPrint('NotificationService error: $e');
      return [];
    }
  }

  /// Mark specific notification as read
  Future<void> markAsRead(String id) async {
    try {
      final saved = await DbHelper.instance.getSetting('read_notifications') ?? '';
      final set = saved.split(',').where((s) => s.isNotEmpty).toSet();
      set.add(id);
      await DbHelper.instance.setSetting('read_notifications', set.join(','));

      // Update in-memory state
      _currentNotifications = _currentNotifications.map((item) {
        if (item.id == id) {
          return item.copyWith(isRead: true);
        }
        return item;
      }).toList();

      unreadCountNotifier.value = _currentNotifications.where((n) => !n.isRead).length;
    } catch (e) {
      debugPrint('NotificationService markAsRead error: $e');
    }
  }

  /// Mark all active notifications as read
  Future<void> markAllAsRead() async {
    try {
      final saved = await DbHelper.instance.getSetting('read_notifications') ?? '';
      final set = saved.split(',').where((s) => s.isNotEmpty).toSet();
      for (final n in _currentNotifications) {
        set.add(n.id);
      }
      await DbHelper.instance.setSetting('read_notifications', set.join(','));

      _currentNotifications = _currentNotifications.map((item) {
        return item.copyWith(isRead: true);
      }).toList();

      unreadCountNotifier.value = 0;
    } catch (e) {
      debugPrint('NotificationService markAllAsRead error: $e');
    }
  }

  /// Clear all notifications (dismiss)
  Future<void> clearAllNotifications() async {
    try {
      final saved = await DbHelper.instance.getSetting('cleared_notifications') ?? '';
      final set = saved.split(',').where((s) => s.isNotEmpty).toSet();
      for (final n in _currentNotifications) {
        set.add(n.id);
      }
      await DbHelper.instance.setSetting('cleared_notifications', set.join(','));

      _currentNotifications = [];
      unreadCountNotifier.value = 0;
    } catch (e) {
      debugPrint('NotificationService clearAllNotifications error: $e');
    }
  }

  /// Quick check & refresh unread count without full fetch
  Future<int> refreshUnreadCount() async {
    final list = await getNotifications();
    AppSync.run();
    return list.where((n) => !n.isRead).length;
  }
}
