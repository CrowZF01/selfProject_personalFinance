import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:finlix/core/services/backup_service.dart';
import 'package:finlix/core/utils/amount_input.dart';
import 'package:finlix/core/utils/budget_period.dart';
import 'package:finlix/core/utils/formatters.dart';
import 'package:finlix/models/account_model.dart';
import 'package:finlix/widgets/animated_amount.dart';
import 'package:finlix/widgets/fade_in_slide.dart';
import 'package:finlix/models/savings_goal_model.dart';
import 'package:finlix/models/transaction_model.dart';

void main() {
  test('TransactionModel toMap/fromMap round trip', () {
    final tx = TransactionModel(
      id: 1,
      title: 'Kopi',
      amount: 25000,
      type: TransactionType.expense,
      categoryId: 'cat_coffee',
      date: DateTime(2026, 12, 9, 10, 30),
      note: 'Kopi',
    );
    final back = TransactionModel.fromMap(tx.toMap());
    expect(back.id, 1);
    expect(back.title, 'Kopi');
    expect(back.amount, 25000);
    expect(back.type, TransactionType.expense);
    expect(back.date, DateTime(2026, 12, 9, 10, 30));
  });

  test('SavingsGoalModel progress calculation', () {
    final goal = SavingsGoalModel(
      title: 'Laptop',
      targetAmount: 1000,
      currentAmount: 250,
      emoji: '💻',
    );
    expect(goal.progressPercent, 25.0);
    expect(goal.remainingAmount, 750);
    expect(goal.isCompleted, false);
  });

  test('IDR currency formatting', () {
    AppFormatters.currencyNotifier.value = 'IDR (Rp)';
    expect(AppFormatters.formatCurrency(150000), 'Rp 150.000');
  });

  test('Periode yang ditampilkan ikut maju saat gajian, kecuali sedang melihat bulan lain', () {
    final november = BudgetPeriod.anchor(DateTime(2026, 12, 24), 25);
    final december = BudgetPeriod.anchor(DateTime(2026, 12, 25), 25);
    expect(november, DateTime(2026, 11, 1));
    expect(december, DateTime(2026, 12, 1));
    DateTime follow(DateTime shown, DateTime? previous) =>
        BudgetPeriod.follow(shown: shown, previous: previous, current: december);
    expect(follow(november, november), december);
    expect(follow(DateTime(2026, 8, 1), november), DateTime(2026, 8, 1));
    expect(follow(DateTime(2026, 12, 23, 9), null), december);
  });

  test('Nominal rupiah bertitik dibaca utuh', () {
    AppFormatters.currencyNotifier.value = 'IDR (Rp)';
    expect(AmountInput.parse('1.500.000'), 1500000);
    expect(AmountInput.parse('1.500'), 1500);
    expect(AmountInput.parse(''), isNull);
    expect(AmountInput.initial(5000000), '5.000.000');
    expect(AmountInput.initial(0), '');
  });

  test('BudgetPeriod mengikuti tanggal gajian', () {
    final p = BudgetPeriod.current(DateTime(2026, 12, 10), 25);
    expect(p.start, DateTime(2026, 11, 25));
    expect(p.lastDay, DateTime(2026, 12, 24));
    // Tanggal gajian 30 di Februari disesuaikan ke hari terakhir bulan.
    final feb = BudgetPeriod.forMonth(2027, 2, 30);
    expect(feb.start, DateTime(2027, 2, 28));
    expect(feb.end, DateTime(2027, 3, 30));
    // Tanggal gajian 1 = bulan kalender.
    final cal = BudgetPeriod.current(DateTime(2026, 12, 10), 1);
    expect(cal.start, DateTime(2026, 12, 1));
    expect(cal.end, DateTime(2027, 1, 1));
  });

  Uint8List bytesOf(Object json) =>
      Uint8List.fromList(utf8.encode(jsonEncode(json)));

  test('Backup valid berhasil dibaca', () {
    final preview = BackupService.instance.parseBackup(bytesOf({
      'app': 'finlix',
      'format_version': 1,
      'schema_version': 1,
      'exported_at': '2026-12-13T07:30:00.000',
      'data': {
        'transactions': [
          {'id': 1, 'title': 'Kopi', 'amount': 25000, 'type': 'expense', 'category_id': 'cat_coffee', 'date': '2026-12-13T07:00:00.000', 'note': null},
        ],
        'savings_goals': [],
        'settings': [
          {'key': 'currency', 'value': 'IDR (Rp)'},
        ],
      },
    }));
    expect(preview.transactionCount, 1);
    expect(preview.goalCount, 0);
    expect(preview.exportedAt, DateTime(2026, 12, 13, 7, 30));
  });

  test('File yang bukan backup FinLix ditolak', () {
    expect(
      () => BackupService.instance.parseBackup(bytesOf({'app': 'lain', 'data': {}})),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => BackupService.instance.parseBackup(Uint8List.fromList(utf8.encode('bukan json'))),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => BackupService.instance.parseBackup(bytesOf({'app': 'finlix', 'schema_version': 99, 'data': {}})),
      throwsA(isA<BackupException>()),
    );
  });

  test('AccountModel & TransferModel round trip', () {
    final a = AccountModel.fromMap(
      const AccountModel(id: 2, name: 'BCA', emoji: '🏦', openingBalance: 150000).toMap(),
    );
    expect(a.name, 'BCA');
    expect(a.openingBalance, 150000);

    final t = TransferModel.fromMap(TransferModel(
      id: 1,
      fromAccountId: 1,
      toAccountId: 2,
      amount: 50000,
      date: DateTime(2026, 12, 13, 9),
    ).toMap());
    expect(t.fromAccountId, 1);
    expect(t.toAccountId, 2);
    expect(t.amount, 50000);
  });

  test('TransactionModel membawa accountId; data lama tanpa account_id tetap terbaca', () {
    final tx = TransactionModel(
      title: 'Makan',
      amount: 20000,
      type: TransactionType.expense,
      categoryId: 'cat_food',
      date: DateTime(2026, 12, 13),
      accountId: 3,
    );
    expect(TransactionModel.fromMap(tx.toMap()).accountId, 3);

    final old = TransactionModel.fromMap({
      'id': 1,
      'title': 'Lama',
      'amount': 1000,
      'type': 'income',
      'category_id': 'cat_salary',
      'date': '2026-12-01T08:00:00.000',
      'note': null,
    });
    expect(old.accountId, isNull);
  });

  test('Backup format lama (schema 1, tanpa dompet) masih bisa dibaca', () {
    final preview = BackupService.instance.parseBackup(Uint8List.fromList(utf8.encode(jsonEncode({
      'app': 'finlix',
      'schema_version': 1,
      'data': {'transactions': [], 'savings_goals': [], 'settings': []},
    }))));
    expect(preview.schemaVersion, 1);
  });

  testWidgets('AnimatedAmount menghitung naik lalu berhenti di nilai akhir', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AnimatedAmount(value: 150000, format: AppFormatters.formatCurrency),
      ),
    ));
    expect(find.text('Rp 150.000'), findsNothing); // masih menghitung dari 0
    await tester.pumpAndSettle();
    expect(find.text('Rp 150.000'), findsOneWidget);
  });

  testWidgets('FadeInSlide akhirnya menampilkan child sepenuhnya', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: FadeInSlide(index: 2, child: Text('halo'))),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final opacity = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(opacity.opacity, 1);
    expect(find.text('halo'), findsOneWidget);
  });
}
