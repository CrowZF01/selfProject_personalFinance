import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/core/l10n/app_strings.dart';
import 'package:finlix/core/logic/first_run.dart';
import 'package:finlix/core/theme/app_theme.dart';
import 'package:finlix/core/utils/amount_input.dart';
import 'package:finlix/screens/startup/onboarding_screen.dart';
import 'package:finlix/screens/startup/splash_intro.dart';
import 'package:finlix/screens/startup/startup_gate.dart';

void main() {
  setUp(() {
    AppStrings.languageNotifier.value = 'id';
    AppTheme.themeNotifier.value = 'warm_peach';
  });
  tearDown(() {
    AppStrings.languageNotifier.value = 'id';
    AppTheme.themeNotifier.value = 'warm_peach';
  });

  group('FirstRun.decide', () {
    bool decide({String? done, String? name, bool tx = false, bool wallet = false}) =>
        FirstRun.decide(
          doneFlag: done,
          userName: name,
          hasTransactions: tx,
          hasCustomWallet: wallet,
        );

    test('tampil hanya untuk aplikasi kosong', () {
      expect(decide(), isTrue);
      expect(decide(name: '  '), isTrue);
      expect(decide(done: 'true'), isFalse);
    });

    test('pengguna lama tidak melihat perkenalan', () {
      expect(decide(name: 'Felix'), isFalse);
      expect(decide(tx: true), isFalse);
      expect(decide(wallet: true), isFalse);
    });
  });

  test('nominal rupiah diberi titik ribuan saat diketik', () {
    const f = RupiahInputFormatter();
    String type(String text) => f
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(type('1500000'), '1.500.000');
    expect(type('1.5000'), '15.000');
    expect(type('abc'), '');
  });

  // Ukuran HP kecil supaya tata letak yang meluber ketahuan.
  Future<void> pumpPhone(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: home));
    await tester.pump(const Duration(milliseconds: 100));
  }

  // Latar dan shiba bergerak terus, jadi pumpAndSettle tidak bisa dipakai.
  Future<void> step(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('perkenalan: empat langkah menyimpan semua isian', (tester) async {
    OnboardingData? saved;
    var done = 0;
    await pumpPhone(
      tester,
      OnboardingScreen(onDone: () => done++, onSave: (d) async => saved = d),
    );

    await tester.tap(find.text(AppStrings.t('onb.start')));
    await step(tester);
    await tester.enterText(find.byType(TextField), 'Felix');
    await tester.tap(find.text(AppStrings.t('onb.next')));
    await step(tester);
    await tester.enterText(find.byType(TextField).first, 'BCA');
    await tester.enterText(find.byType(TextField).last, '2500000');
    expect(find.text('2.500.000'), findsOneWidget);
    await tester.tap(find.text(AppStrings.t('onb.next')));
    await step(tester);
    await tester.ensureVisible(find.text('28'));
    await tester.pump();
    await tester.tap(find.text('28'));
    await step(tester);
    await tester.tap(find.text(AppStrings.t('onb.finish')));
    await step(tester);

    expect(done, 1);
    expect(saved!.name, 'Felix');
    expect(saved!.walletName, 'BCA');
    expect(saved!.openingBalance, 2500000);
    expect(saved!.salaryDay, 28);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('perkenalan: lewati tidak mengubah tanggal gajian dan saldo', (tester) async {
    OnboardingData? saved;
    await pumpPhone(
      tester,
      OnboardingScreen(onDone: () {}, onSave: (d) async => saved = d),
    );
    await tester.tap(find.text(AppStrings.t('onb.skip')));
    await step(tester);
    expect(saved!.name, '');
    expect(saved!.openingBalance, isNull);
    expect(saved!.salaryDay, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('perkenalan: gagal menyimpan tetap di layar yang sama', (tester) async {
    var done = 0;
    await pumpPhone(
      tester,
      OnboardingScreen(
        onDone: () => done++,
        onSave: (_) async => throw Exception('disk penuh'),
      ),
    );
    await tester.tap(find.text(AppStrings.t('onb.skip')));
    await step(tester);
    expect(done, 0);
    expect(find.text(AppStrings.t('onb.save_failed')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('perkenalan: ganti bahasa dan tema langsung berlaku', (tester) async {
    await pumpPhone(
      tester,
      OnboardingScreen(onDone: () {}, onSave: (_) async {}),
    );
    AppStrings.languageNotifier.value = 'en';
    AppTheme.themeNotifier.value = 'dark';
    await step(tester);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('animasi pembuka selesai sendiri lalu menampilkan Home', (tester) async {
    await pumpPhone(
      tester,
      const StartupGate(showOnboarding: false, home: Scaffold(body: Text('isi home'))),
    );
    expect(find.byType(SplashIntro), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(SplashIntro), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.byType(SplashIntro), findsNothing);
    expect(find.text('isi home'), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('animasi pembuka bisa dilewati dengan ketukan', (tester) async {
    await pumpPhone(
      tester,
      const StartupGate(showOnboarding: false, home: Scaffold(body: Text('isi home'))),
    );
    await tester.tap(find.byType(SplashIntro));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.byType(SplashIntro), findsNothing);
  });
}
