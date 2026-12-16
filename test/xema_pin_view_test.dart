import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/core/xema_pin_view.dart';

void main() {
  testWidgets('wrong PIN shows a notice and allows a new attempt',
      (tester) async {
    WalletService.setUserPin('222222');
    addTearDown(WalletService.reset);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final accepted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: XemaPinView(
          showWrongPinNotice: true,
          onBack: () {},
          onPinSuccess: accepted.add,
        ),
      ),
    );
    await tester.pump();

    Future<void> enter(LogicalKeyboardKey digit) async {
      for (var index = 0; index < 6; index++) {
        await tester.sendKeyEvent(digit);
      }
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await enter(LogicalKeyboardKey.digit1);
    expect(find.text('PIN salah'), findsOneWidget);
    expect(
      find.text('PIN salah. Masukkan kembali PIN transaksi kamu.'),
      findsOneWidget,
    );
    expect(accepted, isEmpty);

    await enter(LogicalKeyboardKey.digit2);
    expect(find.text('PIN salah'), findsNothing);
    expect(accepted, ['222222']);
  });
}
