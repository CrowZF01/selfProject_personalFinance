import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/logic/accessories.dart';
import 'package:finlix/core/logic/daily_allowance.dart';
import 'package:finlix/core/logic/period_recap.dart';
import 'package:finlix/core/logic/pin_hash.dart';
import 'package:finlix/core/logic/recurrence.dart';
import 'package:finlix/core/services/reminder_service.dart';
import 'package:finlix/core/utils/budget_period.dart';
import 'package:finlix/models/recurring_model.dart';
import 'package:finlix/models/transaction_model.dart';

TransactionModel tx(
  double amount,
  DateTime date, {
  String category = 'cat_coffee',
  TransactionType type = TransactionType.expense,
}) =>
    TransactionModel(
      title: 'x',
      amount: amount,
      type: type,
      categoryId: category,
      date: date,
      note: '',
    );

RecurringModel rec(
  DateTime next, {
  double amount = 100,
  RecurringFrequency frequency = RecurringFrequency.monthly,
  TransactionType type = TransactionType.expense,
  int? anchorDay,
  bool active = true,
}) =>
    RecurringModel(
      title: 'Kos',
      amount: amount,
      type: type,
      categoryId: 'cat_bills',
      frequency: frequency,
      nextDate: next,
      anchorDay: anchorDay ?? next.day,
      active: active,
    );

void main() {
  group('Transaksi berulang', () {
    test('tagihan tanggal 31 ikut bulan pendek lalu kembali ke 31', () {
      final due = Recurrence.dueUntil(rec(DateTime(2027, 1, 31)), DateTime(2027, 4, 30));
      expect(due, [
        DateTime(2027, 1, 31),
        DateTime(2027, 2, 28),
        DateTime(2027, 3, 31),
        DateTime(2027, 4, 30),
      ]);
    });

    test('harian, mingguan, dan tahunan', () {
      expect(
        Recurrence.next(DateTime(2026, 12, 31), RecurringFrequency.daily, 31),
        DateTime(2027, 1, 1),
      );
      expect(
        Recurrence.next(DateTime(2026, 12, 28), RecurringFrequency.weekly, 28),
        DateTime(2027, 1, 4),
      );
      expect(
        Recurrence.next(DateTime(2028, 2, 29), RecurringFrequency.yearly, 29),
        DateTime(2029, 2, 28),
      );
    });

    test('belum jatuh tempo berarti tidak ada yang dicatat', () {
      expect(
        Recurrence.dueUntil(rec(DateTime(2026, 12, 25)), DateTime(2026, 12, 24, 23, 59)),
        isEmpty,
      );
    });

    test('yang disisihkan hanya pengeluaran aktif setelah hari ini di periode ini', () {
      final now = DateTime(2026, 12, 22, 9);
      final end = DateTime(2027, 1, 25);
      final total = Recurrence.reservedExpenses(
        [
          rec(DateTime(2027, 1, 5), amount: 500),
          rec(DateTime(2026, 12, 23), amount: 10, frequency: RecurringFrequency.weekly),
          rec(DateTime(2027, 1, 25), amount: 999), // sudah periode berikutnya
          rec(DateTime(2027, 1, 5), amount: 999, type: TransactionType.income),
          rec(DateTime(2027, 1, 5), amount: 999, active: false),
        ],
        now,
        end,
      );
      // Mingguan: 23, 30 Des, 6, 13, 20 Jan = 5 kali.
      expect(total, 550);
    });

    test('RecurringModel toMap/fromMap', () {
      final back = RecurringModel.fromMap(rec(DateTime(2027, 1, 31)).toMap());
      expect(back.title, 'Kos');
      expect(back.frequency, RecurringFrequency.monthly);
      expect(back.nextDate, DateTime(2027, 1, 31));
      expect(back.anchorDay, 31);
      expect(back.active, isTrue);
    });
  });

  group('Aman dipakai hari ini', () {
    final now = DateTime(2026, 12, 22, 15);

    test('sisa budget dibagi hari tersisa, belanja hari ini langsung mengurangi', () {
      final a = DailyAllowance.compute(
        transactions: [
          tx(200, DateTime(2026, 12, 5)),
          tx(30, DateTime(2026, 12, 22, 8)),
          tx(999, DateTime(2026, 11, 30)), // periode lalu
          tx(999, DateTime(2026, 12, 22), type: TransactionType.income),
        ],
        budget: 1000,
        salaryDay: 1,
        now: now,
        reserved: 100,
      );
      expect(a.daysLeft, 10); // 22 s/d 31 Des
      expect(a.allowance, 70); // (1000 - 100 - 200) / 10
      expect(a.leftToday, 40);
      expect(a.budgetExceeded, isFalse);
    });

    test('lewat jatah harian dan lewat budget', () {
      final overToday = DailyAllowance.compute(
        transactions: [tx(150, now)],
        budget: 1000,
        salaryDay: 1,
        now: now,
      );
      expect(overToday.leftToday, -50);
      expect(overToday.budgetExceeded, isFalse);

      final over = DailyAllowance.compute(
        transactions: [tx(1200, DateTime(2026, 12, 2))],
        budget: 1000,
        salaryDay: 1,
        now: now,
      );
      expect(over.budgetExceeded, isTrue);
      expect(over.allowance, 0);
    });
  });

  test('Rekap periode menghitung kategori, hari, dan perbandingan', () {
    final period = BudgetPeriod.forMonth(2026, 12, 1);
    final r = PeriodRecap.compute(
      [
        tx(100, DateTime(2026, 12, 1, 8)),
        tx(50, DateTime(2026, 12, 1, 20)),
        tx(120, DateTime(2026, 12, 3), category: 'cat_food'),
        tx(1000, DateTime(2026, 12, 2), type: TransactionType.income),
        tx(300, DateTime(2026, 11, 10)),
      ],
      period,
      BudgetPeriod.forMonth(2026, 11, 1),
    );
    expect(r.expense, 270);
    expect(r.income, 1000);
    expect(r.saved, 730);
    expect(r.changePct, closeTo(-10, 0.001));
    expect(r.categoryTotals.first.key, 'cat_coffee');
    expect(r.categoryTotals.first.value, 150);
    expect(r.biggest!.amount, 120);
    expect(r.priciestDay!.key, DateTime(2026, 12, 1));
    expect(r.daysLogged, 3);
    expect(r.transactionCount, 4);
  });

  group('PIN', () {
    test('sama dengan vektor uji PBKDF2-HMAC-SHA256', () {
      // password "password", salt "salt", 1 dan 2 putaran.
      expect(
        PinHash.hash('password', 'c2FsdA==', rounds: 1),
        'Eg+2z/z4syxD5yJSVsT4N6hlSMkszDVICAWYfLcL4Xs=',
      );
      expect(
        PinHash.hash('password', 'c2FsdA==', rounds: 2),
        'rk0Mla9rRtMtCt/5KPBt0CowP47zwlHf1uLYWpVHTEM=',
      );
    });

    test('cocok hanya untuk PIN dan salt yang sama', () {
      final salt = PinHash.newSalt(Random(1));
      final hash = PinHash.hash('204816', salt, rounds: 3);
      expect(PinHash.matches('204816', salt, hash, rounds: 3), isTrue);
      expect(PinHash.matches('204817', salt, hash, rounds: 3), isFalse);
      expect(PinHash.matches('204816', PinHash.newSalt(Random(2)), hash, rounds: 3), isFalse);
      expect(hash.contains('204816'), isFalse);
    });

    test('masa tunggu mulai dari salah kelima dan ada batasnya', () {
      expect(PinHash.lockout(4), Duration.zero);
      expect(PinHash.lockout(5), const Duration(seconds: 30));
      expect(PinHash.lockout(6), const Duration(minutes: 1));
      expect(PinHash.lockout(50), const Duration(minutes: 16));
    });
  });

  test('Streak terpanjang membuka aksesori', () {
    final days = [
      for (var i = 0; i < 7; i++) tx(1, DateTime(2026, 11, 28 + i, 12)),
      tx(1, DateTime(2026, 12, 20)),
      tx(1, DateTime(2026, 12, 21)),
    ];
    final best = ShibaAccessory.bestStreak(days);
    expect(best, 7);
    expect(ShibaAccessory.isUnlocked('glasses', best), isTrue);
    expect(ShibaAccessory.isUnlocked('flower', best), isFalse);
    expect(ShibaAccessory.isUnlocked('tidak-ada', 999), isFalse);
    expect(ShibaAccessory.bestStreak(const []), 0);
  });

  group('Jadwal notifikasi', () {
    // Selasa, 22 Desember 2026 pukul 15.00.
    final now = DateTime(2026, 12, 22, 15);
    List<PlannedReminder> plan({
      List<TransactionModel> transactions = const [],
      List<RecurringModel> recurring = const [],
      DateTime? lastBackupAt,
    }) =>
        ReminderService.plan(
          now: now,
          hour: 20,
          salaryDay: 25,
          transactions: transactions,
          recurring: recurring,
          lastBackupAt: lastBackupAt,
        );

    test('pengingat malam ini hanya bila hari ini belum mencatat', () {
      final tonight = DateTime(2026, 12, 22, 20);
      expect(plan().any((r) => r.at == tonight), isTrue);
      final logged = plan(transactions: [tx(1, DateTime(2026, 12, 22, 7))]);
      expect(logged.any((r) => r.at == tonight), isFalse);
      expect(logged.any((r) => r.at == DateTime(2026, 12, 23, 20)), isTrue);
    });

    test('gajian, tagihan besok, dan backup hari Minggu', () {
      final items = plan(
        transactions: [tx(1, DateTime(2026, 12, 1))],
        recurring: [rec(DateTime(2027, 1, 5))],
      );
      DateTime at(String key) => items.firstWhere((r) => r.titleKey == key).at;
      expect(at('push.payday_title'), DateTime(2026, 12, 25, 8));
      expect(at('push.recurring_title'), DateTime(2027, 1, 4, 18));
      expect(at('push.backup_title'), DateTime(2026, 12, 27, 10));
      expect(items.map((r) => r.id).toSet().length, items.length);
      expect(items.every((r) => r.at.isAfter(now)), isTrue);
    });

    test('backup baru saja dibuat: ingatkan seminggu kemudian', () {
      final items = plan(
        transactions: [tx(1, DateTime(2026, 12, 1))],
        lastBackupAt: DateTime(2026, 12, 21, 9),
      );
      expect(
        items.firstWhere((r) => r.titleKey == 'push.backup_title').at,
        DateTime(2026, 12, 28, 10),
      );
    });
  });
}
