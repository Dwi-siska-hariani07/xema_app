import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/beranda_screen.dart';

void main() {
  testWidgets(
      'toggling balance visibility switches cleanly between masked and exact nominal without count-up',
      (tester) async {
    var visible = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF8E24AA),
          body: SafeArea(
            child: StatefulBuilder(
              builder: (context, setState) {
                return XemaBalanceRevealRow(
                  balanceText: '250.000',
                  isVisible: visible,
                  scale: 1.0,
                  onToggle: () => setState(() => visible = !visible),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final crossFadeFinder = find.byType(AnimatedCrossFade);
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    expect(
      tester.widget<AnimatedCrossFade>(crossFadeFinder).crossFadeState,
      CrossFadeState.showSecond,
    );
    expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('balance-eye-toggle')));
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      tester.widget<AnimatedCrossFade>(crossFadeFinder).crossFadeState,
      CrossFadeState.showFirst,
    );
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('balance-eye-toggle')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.widget<AnimatedCrossFade>(crossFadeFinder).crossFadeState,
      CrossFadeState.showSecond,
    );
    expect(find.text('250.000'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
  });

  testWidgets('BerandaScreen renders calm menu card with all 8 menu labels and no overflow',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: BerandaScreen()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Transfer'), findsOneWidget);
    expect(find.text('Isi Saldo'), findsOneWidget);
    expect(find.text('Pulsa &\nKuota'), findsOneWidget);
    expect(find.text('PLN'), findsOneWidget);
    expect(find.text('E-Wallet'), findsOneWidget);
    expect(find.text('Investasi\nEmas'), findsOneWidget);
    expect(find.text('Top Up\nGame'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
