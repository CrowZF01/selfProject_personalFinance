import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/art/shiba_art.dart';
import 'package:finlix/core/art/sticker_art.dart';
import 'package:finlix/core/data/default_categories.dart';
import 'package:finlix/core/l10n/app_strings.dart';
import 'package:finlix/core/logic/accessories.dart';
import 'package:finlix/core/logic/daily_allowance.dart';
import 'package:finlix/core/utils/budget_period.dart';
import 'package:finlix/models/category_model.dart';
import 'package:finlix/screens/lock/pin_entry.dart';
import 'package:finlix/widgets/safe_to_spend_card.dart';
import 'package:finlix/widgets/shiba_mascot.dart';
import 'package:finlix/widgets/spending_calendar.dart';

const _petCare = CategoryModel(
  id: 'custom_1',
  name: 'Jajan kucing',
  icon: Icons.label_rounded,
  color: Color(0xFFF8B26A),
  stickerKey: 'c_pet',
);

Widget _app(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  group('Kategori sendiri', () {
    tearDown(() => DefaultCategories.setCustom(const []));

    test('muncul di daftar pilihan dan memakai nama buatan pengguna', () {
      DefaultCategories.setCustom(const [_petCare]);
      expect(DefaultCategories.forType(expense: true).last.id, 'custom_1');
      expect(DefaultCategories.forType(expense: false).any((c) => c.id == 'custom_1'), isFalse);
      expect(AppStrings.category('custom_1'), 'Jajan kucing');
    });

    test('yang diarsipkan tidak bisa dipilih, tapi transaksi lama tetap punya nama', () {
      DefaultCategories.setCustom([
        CategoryModel.fromMap({..._petCare.toMap(), 'archived': 1}),
      ]);
      expect(DefaultCategories.forType(expense: true).any((c) => c.id == 'custom_1'), isFalse);
      expect(
        DefaultCategories.forType(expense: true, include: 'custom_1').last.id,
        'custom_1',
      );
      expect(DefaultCategories.byId('custom_1')?.name, 'Jajan kucing');
    });

    test('semua ikon yang bisa dipilih ada gambarnya', () {
      for (final key in StickerArt.pickable) {
        expect(StickerArt.all[key]?.bg, isNotNull, reason: key);
      }
    });
  });

  testWidgets('semua aksesori bisa digambar di kepala shiba', (tester) async {
    addTearDown(() => ShibaArt.accessory.value = ShibaAccessory.none);
    for (final a in ShibaAccessory.all) {
      ShibaArt.accessory.value = a.id;
      await tester.pumpWidget(_app(const ShibaMascot(pose: ShibaPose.peek, size: 120)));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: a.id);
      expect(AppStrings.idKeys, contains('acc.${a.id}'));
    }
  });

  test('Tingkat warna kalender', () {
    expect(SpendingCalendar.level(0, 100), 0);
    expect(SpendingCalendar.level(1, 100), 1);
    expect(SpendingCalendar.level(30, 100), 2);
    expect(SpendingCalendar.level(60, 100), 3);
    expect(SpendingCalendar.level(100, 100), 4);
    expect(SpendingCalendar.level(10, 0), 0);
  });

  testWidgets('ketuk tanggal di kalender menampilkan jumlahnya', (tester) async {
    await tester.pumpWidget(_app(
      SpendingCalendar(
        period: BudgetPeriod.forMonth(2026, 11, 1),
        daily: {DateTime(2026, 11, 17): 45000},
      ),
    ));
    expect(find.textContaining('45.000'), findsNothing);
    await tester.tap(find.text('17'));
    await tester.pump();
    expect(find.textContaining('45.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu aman dipakai menampilkan sisa jatah hari ini', (tester) async {
    await tester.pumpWidget(_app(
      const SafeToSpendCard(
        data: DailyAllowance(
          budget: 1000000,
          spentInPeriod: 100000,
          spentToday: 20000,
          reserved: 0,
          daysLeft: 10,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    // (1.000.000 - 80.000) / 10 - 20.000
    expect(find.text('Rp 72.000'), findsOneWidget);
    expect(find.text(AppStrings.t('safe.title')), findsOneWidget);
  });

  testWidgets('PIN: enam ketukan mengirim PIN, yang salah menampilkan pesan', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tried = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PinEntry(
          title: 'Masukkan PIN',
          onComplete: (pin) async {
            tried.add(pin);
            return pin == '204816' ? null : 'PIN salah';
          },
        ),
      ),
    ));

    Future<void> type(String pin) async {
      for (final d in pin.split('')) {
        await tester.tap(find.text(d));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
    }

    await type('111111');
    expect(tried, ['111111']);
    expect(find.text('PIN salah'), findsOneWidget);

    await type('204816');
    expect(tried, ['111111', '204816']);
    expect(find.text('PIN salah'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
