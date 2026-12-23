import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/art/shiba_art.dart';
import 'package:finlix/core/art/shiba_look.dart';
import 'package:finlix/core/art/shiba_scene_art.dart';
import 'package:finlix/core/art/shiba_walk.dart';
import 'package:finlix/core/art/shiba_wear_art.dart';
import 'package:finlix/core/l10n/app_strings.dart';
import 'package:finlix/core/logic/shiba_day.dart';
import 'package:finlix/core/services/shiba_moments.dart';
import 'package:finlix/core/services/shiba_prefs.dart';
import 'package:finlix/models/transaction_model.dart';
import 'package:finlix/screens/profile/shiba_profile_screen.dart';
import 'package:finlix/widgets/glass_card.dart';
import 'package:finlix/widgets/receipt_field.dart';
import 'package:finlix/widgets/shiba_card.dart';
import 'package:finlix/widgets/shiba_mascot.dart';
import 'package:finlix/widgets/shiba_refresh.dart';
import 'package:finlix/widgets/shiba_scene.dart';
import 'package:finlix/widgets/walking_shiba.dart';

TransactionModel _tx(DateTime date) => TransactionModel(
      title: 'Kopi',
      amount: 10000,
      type: TransactionType.expense,
      categoryId: 'cat_coffee',
      date: date,
    );

Widget _app(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 340, child: child))),
    );

void main() {
  group('Waktu dan hari spesial', () {
    test('bagian hari mengikuti jam', () {
      DayPart at(int hour) => DayPart.at(DateTime(2026, 12, 23, hour));
      expect(at(4), DayPart.night);
      expect(at(5), DayPart.morning);
      expect(at(10), DayPart.day);
      expect(at(18), DayPart.evening);
      expect(at(21), DayPart.night);
    });

    test('tanggal Lebaran dan rentang tiga harinya', () {
      expect(Holiday.eidDate(1448), DateTime.utc(2027, 3, 10));
      expect(Holiday.eidDate(1449), DateTime.utc(2028, 2, 27));
      expect(Holiday.forDate(DateTime(2027, 3, 9, 23)), isNull);
      expect(Holiday.forDate(DateTime(2027, 3, 10)), Holiday.eid);
      expect(Holiday.forDate(DateTime(2027, 3, 12, 20)), Holiday.eid);
      expect(Holiday.forDate(DateTime(2027, 3, 13)), isNull);
      // 2033 punya dua Lebaran.
      expect(Holiday.forDate(DateTime(2033, 1, 3)), Holiday.eid);
      expect(Holiday.forDate(DateTime(2033, 12, 23)), Holiday.eid);
    });

    test('17 Agustus, tahun baru, dan ulang tahun', () {
      expect(Holiday.forDate(DateTime(2027, 8, 17)), Holiday.independence);
      expect(Holiday.forDate(DateTime(2026, 12, 31)), Holiday.newYear);
      expect(Holiday.forDate(DateTime(2027, 1, 1)), Holiday.newYear);
      expect(Holiday.forDate(DateTime(2026, 12, 23)), isNull);
      expect(Holiday.forDate(DateTime(2027, 8, 17), birthday: '08-17'), Holiday.birthday);
      expect(Holiday.forDate(DateTime(2027, 2, 28), birthday: '02-29'), Holiday.birthday);
      expect(Holiday.forDate(DateTime(2028, 2, 28), birthday: '02-29'), isNot(Holiday.birthday));
      expect(Holiday.forDate(DateTime(2027, 5, 5), birthday: 'rusak'), isNull);
    });

    test('hari spesial mengganti topi sementara tanpa menghapus pilihan', () {
      addTearDown(() {
        ShibaArt.outfit.value = const ShibaOutfit();
        ShibaPrefs.refreshDay(DateTime(2026, 12, 23));
      });
      ShibaArt.outfit.value = const ShibaOutfit(head: 'crown', neck: 'scarf');
      ShibaPrefs.refreshDay(DateTime(2027, 8, 17));
      expect(ShibaArt.worn, const ShibaOutfit(head: 'band', neck: 'scarf'));
      ShibaPrefs.refreshDay(DateTime(2027, 8, 18));
      expect(ShibaArt.worn, const ShibaOutfit(head: 'crown', neck: 'scarf'));
    });
  });

  group('Mangkuk', () {
    test('kosong bila hari ini belum mencatat, berkurang saat malam', () {
      final yesterday = _tx(DateTime(2026, 12, 22, 9));
      final empty = BowlState.compute([yesterday], DateTime(2026, 12, 23, 9));
      expect(empty.fed, isFalse);
      expect(empty.fill, 0);
      expect(empty.week, [false, false, false, false, false, true, false]);

      final today = _tx(DateTime(2026, 12, 23, 8));
      expect(BowlState.compute([today, today], DateTime(2026, 12, 23, 9)).todayCount, 2);
      expect(BowlState.compute([today], DateTime(2026, 12, 23, 9)).fill, 3);
      expect(BowlState.compute([today], DateTime(2026, 12, 23, 22)).fill, 1);
    });

    test('kegiatan: makan > hari spesial > tidur > menunggu', () {
      ShibaActivity act(
        DayPart part, {
        bool fed = true,
        bool eating = false,
        Holiday? holiday,
      }) =>
          shibaActivity(part: part, fed: fed, eating: eating, holiday: holiday);
      expect(act(DayPart.night, eating: true), ShibaActivity.eating);
      expect(act(DayPart.night, holiday: Holiday.eid), ShibaActivity.celebrating);
      expect(act(DayPart.night, fed: false), ShibaActivity.sleeping);
      expect(act(DayPart.day, fed: false), ShibaActivity.waiting);
      expect(act(DayPart.morning), ShibaActivity.yawning);
      expect(act(DayPart.day), ShibaActivity.playing);
      expect(act(DayPart.evening), ShibaActivity.resting);
    });

    testWidgets('semua adegan bisa digambar, terang dan hemat baterai', (tester) async {
      addTearDown(() => GlassCard.blurEnabled = true);
      for (final motion in [true, false]) {
        GlassCard.blurEnabled = motion;
        for (final activity in ShibaActivity.values) {
          for (final holiday in activity == ShibaActivity.celebrating
              ? Holiday.values
              : <Holiday?>[null]) {
            await tester.pumpWidget(_app(
              ShibaScene(
                key: UniqueKey(),
                activity: activity,
                part: DayPart.values[activity.index % DayPart.values.length],
                fill: activity.index % 4,
                holiday: holiday,
              ),
            ));
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull, reason: '$activity $holiday $motion');
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('shiba makan setelah transaksi tersimpan, lalu kembali', (tester) async {
      final now = DateTime(2026, 12, 23, 13);
      await tester.pumpWidget(_app(ShibaCard(transactions: [_tx(now)], now: now)));
      expect(find.text(AppStrings.t('bowl.fed', args: {'n': '1'})), findsOneWidget);
      ShibaMoments.saved.value++;
      await tester.pump();
      expect(find.text(AppStrings.t('bowl.eating')), findsOneWidget);
      await tester.pump(ShibaCard.mealTime + const Duration(milliseconds: 100));
      expect(find.text(AppStrings.t('bowl.eating')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  test('nama shiba dipakai di teks', () {
    addTearDown(() => AppStrings.shibaName.value = '');
    expect(AppStrings.t('analytics.insight_title'), 'Kata Shiba');
    AppStrings.shibaName.value = 'Mochi';
    expect(AppStrings.t('analytics.insight_title'), 'Kata Mochi');
    expect(AppStrings.t('push.evening_title'), contains('Mochi'));
  });

  group('Setelan', () {
    test('semua pilihan punya nama di kedua bahasa dan gambar di semua pose', () {
      ShibaOutfit.choices.forEach((slot, ids) {
        for (final id in ids) {
          final key = 'wear.${slot.name}.$id';
          expect(AppStrings.idKeys, contains(key));
          expect(AppStrings.enKeys, contains(key));
        }
      });
      const c = ShibaOutfit.choices;
      Iterable<String> items(WearSlot slot) => c[slot]!.where((id) => id != ShibaOutfit.none);
      expect(ShibaWearArt.frontHead.keys, containsAll(items(WearSlot.head)));
      expect(ShibaWearArt.sideHead.keys, containsAll(items(WearSlot.head)));
      expect(ShibaWearArt.frontEye.keys, containsAll(items(WearSlot.eye)));
      expect(ShibaWearArt.sideEye.keys, containsAll(items(WearSlot.eye)));
      for (final art in [
        ShibaWearArt.frontNeck,
        ShibaWearArt.sideNeck,
        ShibaWearArt.sideHang,
        ShibaWearArt.curlNeck,
      ]) {
        expect(art.keys, containsAll(items(WearSlot.neck)));
      }
      for (final art in [
        ShibaWearArt.tops,
        ShibaWearArt.frontTop,
        ShibaWearArt.sideTop,
        ShibaWearArt.curlTop,
      ]) {
        expect(art.keys, containsAll(items(WearSlot.top)));
      }
      expect(ShibaWearArt.feet.keys, containsAll(items(WearSlot.feet)));
      expect(ShibaWearArt.frontFeet.keys, containsAll(items(WearSlot.feet)));
    });

    test('disimpan dan dibaca kembali; id asing diabaikan', () {
      const outfit = ShibaOutfit(head: 'beanie', top: 'sweater', coat: 'cream');
      expect(ShibaOutfit.decode(outfit.encode()), outfit);
      expect(ShibaOutfit.decode(''), const ShibaOutfit());
      expect(ShibaOutfit.decode('topi-aneh,sun'), const ShibaOutfit(eye: 'sun'));
    });

    test('aksesori versi lama ikut terbawa', () {
      expect(ShibaOutfit.fromOldAccessory('glasses'), const ShibaOutfit(eye: 'round'));
      expect(ShibaOutfit.fromOldAccessory('party'), const ShibaOutfit(head: 'party'));
      expect(ShibaOutfit.fromOldAccessory('none'), const ShibaOutfit());
    });

    test('bulu mengikuti tema kecuali warnanya dipilih sendiri', () {
      ShibaCoat coat(String id, bool dark) => ShibaLook(ShibaOutfit(coat: id), dark: dark).c;
      expect(coat('auto', false), ShibaCoat.orange);
      expect(coat('auto', true), ShibaCoat.black);
      expect(coat('cream', true), ShibaCoat.creamy);
      expect(coat('orange', true), ShibaCoat.orange);
    });

    testWidgets('setiap barang tergambar duduk, samping, dan berjalan', (tester) async {
      for (final MapEntry(key: slot, value: ids) in ShibaOutfit.choices.entries) {
        for (final id in ids) {
          final outfit = const ShibaOutfit().wear(slot, id);
          final look = ShibaLook(outfit, dark: false);
          await tester.pumpWidget(_app(
            Column(
              children: [
                ShibaMascot(pose: ShibaPose.sit, size: 60, outfit: outfit),
                ShibaCloseUp(slot: slot, outfit: outfit),
                for (final svg in [
                  ShibaSceneArt.standBody(look),
                  ShibaSceneArt.eatHead(look),
                  ShibaSceneArt.playBody(look),
                  ShibaSceneArt.curlFront(look),
                ])
                  SvgPicture.string(svg, height: 40),
                CustomPaint(
                  size: const Size(135, 100),
                  painter: ShibaWalkPainter(phase: 0.2, look: look, coin: true),
                ),
              ],
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$slot $id');
        }
      }
    });

    testWidgets('halaman shiba: mencoba tidak langsung mengganti setelan', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: ShibaProfileScreen()));
      expect(find.text(AppStrings.t('wear.worn')), findsOneWidget);
      await tester.tap(find.text(AppStrings.t('wear.head.crown')));
      await tester.pump();
      expect(find.text(AppStrings.t('wear.wear')), findsOneWidget);
      expect(ShibaArt.outfit.value, const ShibaOutfit());
      await tester.tap(find.text(AppStrings.t('wear.feet')));
      await tester.pump();
      expect(find.text(AppStrings.t('wear.feet.boots')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('transaksi tersimpan: shiba lari membawa koin', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Stack(children: [WalkingShiba(firstDelay: Duration(minutes: 5))]),
        ),
      ),
    );
    final dog = find.byKey(const ValueKey('walking-shiba'));
    await tester.pump(const Duration(seconds: 1));
    expect(dog, findsNothing);
    ShibaMoments.saved.value++;
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(dog, findsOneWidget);
    final painter = tester.widget<CustomPaint>(dog).painter! as ShibaWalkPainter;
    expect(painter.coin, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tarik untuk memuat ulang memanggil onRefresh', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ShibaRefresh(
          onRefresh: () async => calls++,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [SizedBox(height: 200, child: Text('isi'))],
          ),
        ),
      ),
    ));
    await tester.fling(find.text('isi'), const Offset(0, 320), 1000);
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('foto struk: tampil, lalu bisa dihapus', (tester) async {
    // PNG 1x1 piksel.
    final image = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    var removed = false;
    await tester.pumpWidget(_app(
      ReceiptField(image: image, onChanged: (value) => removed = value == null),
    ));
    expect(find.byType(ReceiptThumbnail), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(removed, isTrue);
  });
}
