import 'package:finlix/core/art/shiba_art.dart';
import 'package:finlix/core/art/sticker_art.dart';
import 'package:finlix/core/data/default_categories.dart';
import 'package:finlix/core/l10n/app_strings.dart';
import 'package:finlix/widgets/glass_card.dart';
import 'package:finlix/widgets/pastel_background.dart';
import 'package:finlix/widgets/shiba_mascot.dart';
import 'package:finlix/widgets/sticker_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppStrings', () {
    test('kunci bahasa Indonesia dan Inggris sama persis', () {
      expect(AppStrings.idKeys.difference(AppStrings.enKeys), isEmpty);
      expect(AppStrings.enKeys.difference(AppStrings.idKeys), isEmpty);
    });

    test('t() mengganti parameter dan jatuh ke nama kunci bila tidak ada', () {
      expect(AppStrings.t('profile.streak', args: {'n': '7'}), contains('7'));
      expect(AppStrings.t('kunci.tidak.ada'), 'kunci.tidak.ada');
    });

    test('setiap kategori bawaan punya nama di kedua bahasa dan ikon stiker', () {
      final all = [
        ...DefaultCategories.expenseCategories,
        ...DefaultCategories.incomeCategories,
      ];
      for (final cat in all) {
        expect(AppStrings.idKeys, contains('cat.${cat.id}'), reason: cat.id);
        expect(AppStrings.enKeys, contains('cat.${cat.id}'), reason: cat.id);
        final key = StickerArt.categoryKey[cat.id];
        expect(key, isNotNull, reason: 'ikon untuk ${cat.id}');
        expect(StickerArt.all.containsKey(key), isTrue, reason: key);
      }
    });
  });

  group('ShibaArt', () {
    test('semua pose menghasilkan SVG di mode terang dan gelap', () {
      for (final pose in ShibaPose.values) {
        for (final dark in [false, true]) {
          final svg = ShibaArt.svg(pose, dark: dark);
          expect(svg.startsWith('<svg'), isTrue, reason: '$pose');
          expect(svg.endsWith('</svg>'), isTrue, reason: '$pose');
        }
      }
    });
  });

  group('Widget fondasi', () {
    testWidgets('ShibaMascot, StickerIcon, GlassCard, PastelBackground tampil', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PastelBackground(
              child: SingleChildScrollView(
               child: Column(
                children: [
                  for (final pose in ShibaPose.values) ShibaMascot(pose: pose, size: 60),
                  StickerIcon.category('cat_coffee'),
                  StickerIcon.category('cat_tidak_ada'),
                  const StickerIcon('nav_home'),
                  const GlassCard(child: Text('kaca')),
                  const GlassCard(blur: false, child: Text('solid')),
                ],
               ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1)); // latar bergerak terus-menerus: jangan pumpAndSettle
      expect(find.byType(ShibaMascot), findsNWidgets(ShibaPose.values.length));
      expect(find.text('kaca'), findsOneWidget);
      expect(find.text('solid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('GlassCard tanpa blur global tetap tampil', (tester) async {
      GlassCard.blurEnabled = false;
      addTearDown(() => GlassCard.blurEnabled = true);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: GlassCard(child: Text('halo')))),
      );
      expect(find.text('halo'), findsOneWidget);
    });
  });
}
