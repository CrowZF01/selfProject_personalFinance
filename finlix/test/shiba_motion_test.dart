import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/art/shiba_art.dart';
import 'package:finlix/core/theme/app_theme.dart';
import 'package:finlix/widgets/confetti_burst.dart';
import 'package:finlix/widgets/glass_card.dart';
import 'package:finlix/widgets/reactive_shiba.dart';
import 'package:finlix/widgets/walking_shiba.dart';

void main() {
  group('Seni shiba berlapis', () {
    test('pose badan penuh terpecah jadi empat lapisan SVG', () {
      for (final pose in [ShibaPose.sit, ShibaPose.sleepy, ShibaPose.celebrate]) {
        for (final dark in [false, true]) {
          final parts = ShibaArt.parts(pose, dark: dark);
          expect(parts, isNotNull, reason: '$pose');
          for (final svg in [parts!.tail, parts.torso, parts.head, parts.front]) {
            expect(svg.startsWith('<svg'), isTrue);
            expect(svg.endsWith('</svg>'), isTrue);
          }
        }
      }
    });

    test('pose kepala saja tidak punya lapisan', () {
      expect(ShibaArt.parts(ShibaPose.peek), isNull);
      expect(ShibaArt.parts(ShibaPose.avatar), isNull);
      expect(ShibaArt.isFullBody(ShibaPose.sit), isTrue);
      expect(ShibaArt.isFullBody(ShibaPose.peekHappy), isFalse);
    });

    test('lapisan shiba tampak samping lengkap di mode terang dan gelap', () {
      for (final dark in [false, true]) {
        final layers = [
          ShibaArt.walkShadow(dark: dark),
          ShibaArt.walkTail(dark: dark),
          ShibaArt.walkTorso(dark: dark),
          ShibaArt.walkHead(dark: dark),
          for (final x in ShibaArt.walkLegX) ...[
            ShibaArt.walkThigh(x, far: true, dark: dark),
            ShibaArt.walkShin(x, far: false, dark: dark),
          ],
        ];
        for (final svg in layers) {
          expect(svg.startsWith('<svg'), isTrue);
          expect(svg.endsWith('</svg>'), isTrue);
          expect(svg.contains('viewBox="0 0 230 160"'), isTrue);
        }
      }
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
      // Empat lapisan: ekor, badan, kepala, kaki depan.
      expect(find.byType(SvgPicture), findsNWidgets(4));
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
      expect(find.byType(SvgPicture), findsNWidgets(4));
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
                  walkDuration: Duration(seconds: 2),
                ),
              ],
            ),
          ),
        ),
      );
      // Belum jalan.
      expect(find.byType(SvgPicture), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      // Sedang berjalan: bayangan, ekor, badan, kepala, 4 paha, 4 betis = 12 lapisan.
      expect(find.byType(SvgPicture), findsNWidgets(12));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.byType(SvgPicture), findsNothing);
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
      expect(find.byKey(const ValueKey('shiba-head-sit-light')), findsOneWidget);
      AppTheme.themeNotifier.value = 'dark';
      await tester.pump();
      expect(find.byKey(const ValueKey('shiba-head-sit-dark')), findsOneWidget);
      expect(find.byKey(const ValueKey('shiba-head-sit-light')), findsNothing);
      AppTheme.themeNotifier.value = 'warm_peach';
      await tester.pump();
      expect(find.byKey(const ValueKey('shiba-tail-sit-light')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('ganti tema ke gelap saat shiba berjalan mengganti seluruh lapisan', (tester) async {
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
                  walkDuration: Duration(seconds: 3),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('walk-head-light-100.0')), findsOneWidget);
      AppTheme.themeNotifier.value = 'dark';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('walk-head-dark-100.0')), findsOneWidget);
      expect(find.byKey(const ValueKey('walk-head-light-100.0')), findsNothing);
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
                  walkDuration: Duration(seconds: 2),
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
