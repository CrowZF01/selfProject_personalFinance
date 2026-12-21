import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/l10n/app_strings.dart';
import 'package:finlix/core/logic/shiba_mood.dart';
import 'package:finlix/models/transaction_model.dart';
import 'package:finlix/widgets/paw_tap_layer.dart';
import 'package:finlix/widgets/reactive_shiba.dart';

TransactionModel _tx(DateTime date, double amount,
    {String cat = 'cat_coffee', TransactionType type = TransactionType.expense}) {
  return TransactionModel(
    title: 't',
    amount: amount,
    type: type,
    categoryId: cat,
    date: date,
  );
}

void main() {
  // Tanggal tetap: gajian tanggal 1 = bulan kalender biasa.
  final now = DateTime(2026, 12, 18, 10);

  ShibaMood mood(List<TransactionModel> txs, {double budget = 1000, int salaryDay = 1}) =>
      ShibaMoodEngine.compute(
        transactions: txs,
        budget: budget,
        salaryDay: salaryDay,
        now: now,
      );

  test('belum ada transaksi -> menyambut', () {
    expect(mood([]).bubbleKey, 'mood.welcome');
  });

  test('lewat budget -> cemas', () {
    final m = mood([_tx(now, 1200)]);
    expect(m.pose, ShibaPose.peekWorried);
    expect(m.bubbleKey, 'mood.over');
  });

  test('>= 80% budget -> cemas dengan persentase', () {
    final m = mood([_tx(now, 850)]);
    expect(m.bubbleKey, 'mood.near');
    expect(m.args['pct'], '85');
  });

  test('hari ini belum mencatat -> ngantuk', () {
    final m = mood([_tx(now.subtract(const Duration(days: 2)), 10)]);
    expect(m.pose, ShibaPose.peekSleepy);
    expect(m.bubbleKey, 'mood.not_logged');
  });

  test('gajian <= 3 hari lagi -> hitung mundur', () {
    // Gajian tanggal 20: periode berjalan 20 Nov - 19 Des, berakhir 20 Des (2 hari lagi).
    final m = mood([_tx(now, 10)], salaryDay: 20);
    expect(m.bubbleKey, 'mood.payday');
    expect(m.args['n'], '2');
  });

  test('kategori sering dalam seminggu -> komentar', () {
    final txs = [for (var i = 0; i < 4; i++) _tx(now.subtract(Duration(days: i)), 10)];
    final m = mood(txs);
    expect(m.bubbleKey, 'mood.frequent');
    expect(m.args['n'], '4');
  });

  test('hemat (< 50% budget) -> senang', () {
    final m = mood([_tx(now, 100)]);
    expect(m.pose, ShibaPose.peekHappy);
    expect(m.bubbleKey, 'mood.good');
  });

  test('streak >= 7 hari -> merayakan', () {
    // 7 hari berturut-turut, masing-masing kategori berbeda supaya aturan "sering" tidak terpicu.
    final cats = ['cat_food', 'cat_coffee', 'cat_bills', 'cat_transport', 'cat_shopping', 'cat_gift', 'cat_groceries'];
    final txs = [for (var i = 0; i < 7; i++) _tx(now.subtract(Duration(days: i)), 10, cat: cats[i])];
    final m = mood(txs);
    expect(m.bubbleKey, 'mood.streak');
    expect(m.args['n'], '7');
    expect(ShibaMoodEngine.streakDays(txs, now), 7);
  });

  test('streak dihitung dari kemarin bila hari ini belum mencatat', () {
    final txs = [
      _tx(now.subtract(const Duration(days: 1)), 10),
      _tx(now.subtract(const Duration(days: 2)), 10),
    ];
    expect(ShibaMoodEngine.streakDays(txs, now), 2);
  });

  test('rekap mingguan membandingkan 7 hari terakhir dengan 7 hari sebelumnya', () {
    final txs = [
      _tx(now, 60),
      _tx(now.subtract(const Duration(days: 6)), 20),
      _tx(now.subtract(const Duration(days: 7)), 50),
      _tx(now.subtract(const Duration(days: 13)), 50),
      _tx(now.subtract(const Duration(days: 14)), 999), // di luar dua minggu
      _tx(now, 500, type: TransactionType.income), // pemasukan diabaikan
    ];
    final r = WeeklyRecap.compute(txs, now);
    expect(r.thisWeek, 80);
    expect(r.lastWeek, 100);
    expect(r.changePct, closeTo(-20, 0.001));
    expect(WeeklyRecap.compute([_tx(now, 10)], now).changePct, isNull);
  });

  test('semua kunci mood ada di bahasa Indonesia & Inggris', () {
    const keys = [
      'mood.welcome', 'mood.over', 'mood.near', 'mood.not_logged',
      'mood.payday', 'mood.frequent', 'mood.good', 'mood.streak',
      'analytics.recap_first', 'analytics.recap_less', 'analytics.recap_more',
      'analytics.recap_same', 'pots.note_almost', 'add.quick', 'common.undo',
      ...ShibaMoodEngine.tapKeys,
    ];
    for (final k in keys) {
      expect(AppStrings.idKeys.contains(k), isTrue, reason: k);
      expect(AppStrings.enKeys.contains(k), isTrue, reason: k);
    }
  });

  testWidgets('ReactiveShiba bereaksi saat diketuk', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: ReactiveShiba(pose: ShibaPose.peek, onTap: () => taps++),
        ),
      ),
    ));
    await tester.tap(find.byType(ReactiveShiba));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('PawTapLayer tidak menghalangi ketukan', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => PawTapLayer(child: child!),
      home: Scaffold(
        body: Center(
          child: ElevatedButton(onPressed: () => pressed++, child: const Text('ok')),
        ),
      ),
    ));
    await tester.tap(find.text('ok'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(pressed, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
