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
}
