import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finlix/widgets/pot_jar.dart';
import 'package:finlix/widgets/glass_card.dart';

void main() {
  testWidgets('PotJar tampil untuk progres 0, setengah, dan penuh', (tester) async {
    for (final p in [0.0, 0.5, 1.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PotJar(
                progress: p,
                liquid: Colors.orange,
                child: const Text('x'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PotJar), findsOneWidget);
    }
  });

  testWidgets('GlassCard tetap tampil saat blur dimatikan (hemat baterai)', (tester) async {
    GlassCard.blurEnabled = false;
    addTearDown(() => GlassCard.blurEnabled = true);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: GlassCard(child: Text('halo'))),
      ),
    );
    expect(find.text('halo'), findsOneWidget);
  });
}
