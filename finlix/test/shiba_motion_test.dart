import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/art/shiba_art.dart';
import 'package:finlix/core/art/shiba_walk.dart';
import 'package:finlix/core/theme/app_theme.dart';
import 'package:finlix/widgets/confetti_burst.dart';
import 'package:finlix/widgets/glass_card.dart';
import 'package:finlix/widgets/reactive_shiba.dart';
import 'package:finlix/widgets/walking_shiba.dart';

void main() {
  group('Seni shiba berlapis', () {
    test('pose badan penuh terpecah jadi tiga lapisan SVG', () {
      for (final pose in [
        ShibaPose.sit,
        ShibaPose.sleepy,
        ShibaPose.happy,
        ShibaPose.celebrate,
      ]) {
        for (final dark in [false, true]) {
          final parts = ShibaArt.parts(pose, dark: dark);
          expect(parts, isNotNull, reason: '$pose');
          for (final svg in [parts!.tail, parts.torso, parts.head]) {
            expect(svg.startsWith('<svg'), isTrue);
            expect(svg.endsWith('</svg>'), isTrue);
          }
        }
      }
    });

    test('pose senang memakai badan duduk biasa, kaki depan tetap di tanah', () {
      final sit = ShibaArt.parts(ShibaPose.sit)!;
      final happy = ShibaArt.parts(ShibaPose.happy)!;
      final celebrate = ShibaArt.parts(ShibaPose.celebrate)!;
      expect(happy.torso, sit.torso);
      expect(celebrate.head, happy.head);
      expect(happy.head, isNot(sit.head));
      expect(celebrate.torso.length, greaterThan(sit.torso.length));
    });

    test('pose kepala saja tidak punya lapisan', () {
      expect(ShibaArt.parts(ShibaPose.peek), isNull);
      expect(ShibaArt.parts(ShibaPose.avatar), isNull);
      expect(ShibaArt.isFullBody(ShibaPose.sit), isTrue);
      expect(ShibaArt.isFullBody(ShibaPose.peekHappy), isFalse);
    });

    testWidgets('shiba berjalan bisa digambar di semua fase, terang dan gelap', (tester) async {
      for (final dark in [false, true]) {
        for (var i = 0; i <= 24; i++) {
          await tester.pumpWidget(
            Center(
              child: CustomPaint(
                size: const Size(135, 100),
                painter: ShibaWalkPainter(
                  phase: i / 24,
                  look: ShibaArt.look(dark: dark),
                  dark: dark,
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: 'fase $i, gelap $dark');
        }
      }
    });

    test('lama melintas mengikuti lebar layar (telapak tidak meluncur)', () {
      final narrow = WalkingShiba.crossingTime(360, 132);
      final wide = WalkingShiba.crossingTime(720, 132);
      expect(narrow.inSeconds, inInclusiveRange(8, 14));
      expect(wide, greaterThan(narrow));
    });
  });

  group('Gerak', () {
    testWidgets('ReactiveShiba badan penuh tampil dan bergerak tanpa error', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: ReactiveShiba(pose: ShibaPose.sit, size: 120)),
          ),
        ),
      );
      // Tiga lapisan: ekor, badan, kepala.
      expect(find.byType(SvgPicture), findsNWidgets(3));
      // Lewati beberapa detik: gerak acak (lompat/miring/geleng/ekor) boleh berjalan.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 700));
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ReactiveShiba ngantuk tetap tampil', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: ReactiveShiba(pose: ShibaPose.sleepy, size: 130)),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(find.byType(ReactiveShiba), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('mode hemat baterai: tidak ada gerak acak, gambar tetap tampil', (tester) async {
      GlassCard.blurEnabled = false;
      addTearDown(() => GlassCard.blurEnabled = true);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: ReactiveShiba(pose: ShibaPose.celebrate, size: 100)),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 700));
      }
      expect(find.byType(SvgPicture), findsNWidgets(3));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ketuk lima kali cepat memunculkan konfeti lalu hilang sendiri', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: ReactiveShiba(pose: ShibaPose.sit, size: 120)),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byType(ReactiveShiba));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(ConfettiOverlay), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2500));
      expect(find.byType(ConfettiOverlay), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('WalkingShiba berjalan melintas lalu hilang', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                WalkingShiba(
                  size: 100,
                  firstDelay: Duration(milliseconds: 50),
                  minGap: Duration(seconds: 30),
                  maxGap: Duration(seconds: 31),
                ),
              ],
            ),
          ),
        ),
      );
      // Belum jalan.
      final dog = find.byKey(const ValueKey('walking-shiba'));
      expect(dog, findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(dog, findsOneWidget);
      await tester.pump(WalkingShiba.crossingTime(800, 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(dog, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ganti tema terang/gelap langsung mengganti gambar ReactiveShiba', (tester) async {
      addTearDown(() => AppTheme.themeNotifier.value = 'warm_peach');
      AppTheme.themeNotifier.value = 'warm_peach';
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: ReactiveShiba(pose: ShibaPose.sit, size: 120)),
          ),
        ),
      );
      // Key tiap lapisan adalah isi SVG-nya.
      Finder head(bool dark) =>
          find.byKey(ValueKey(ShibaArt.parts(ShibaPose.sit, dark: dark)!.head));
      expect(head(false), findsOneWidget);
      AppTheme.themeNotifier.value = 'dark';
      await tester.pump();
      expect(head(true), findsOneWidget);
      // Gambar lama hanya boleh ada di dalam gambar baru, sebagai pengganti selama dimuat.
      expect(
        head(false).evaluate().length,
        find.descendant(of: head(true), matching: head(false)).evaluate().length,
      );
      AppTheme.themeNotifier.value = 'warm_peach';
      await tester.pump();
      expect(head(false), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ganti tema ke gelap saat shiba berjalan langsung mengganti warnanya', (tester) async {
      addTearDown(() => AppTheme.themeNotifier.value = 'warm_peach');
      AppTheme.themeNotifier.value = 'warm_peach';
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                WalkingShiba(
                  size: 100,
                  firstDelay: Duration(milliseconds: 10),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 400));
      bool isDark() {
        final paint = tester.widget<CustomPaint>(find.byKey(const ValueKey('walking-shiba')));
        return (paint.painter! as ShibaWalkPainter).dark;
      }

      expect(isDark(), isFalse);
      AppTheme.themeNotifier.value = 'dark';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(isDark(), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('WalkingShiba tidak menghalangi ketukan', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Center(
                  child: ElevatedButton(
                    onPressed: () => tapped++,
                    child: const Text('tombol'),
                  ),
                ),
                const WalkingShiba(
                  size: 100,
                  firstDelay: Duration(milliseconds: 10),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('tombol'));
      expect(tapped, 1);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
