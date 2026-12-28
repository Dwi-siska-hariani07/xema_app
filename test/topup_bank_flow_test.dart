import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/topup_screen.dart';

void main() {
  testWidgets('reopening SeaBank VA instructions never credits the wallet',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiService.authToken = null;
    WalletService.reset();
    addTearDown(WalletService.reset);
    final balance = WalletService.saldo;
    final transactions = WalletService.transactions;

    await tester.pumpWidget(const MaterialApp(home: TopUpScreen()));
    await tester.pumpAndSettle();

    for (var attempt = 0; attempt < 2; attempt++) {
      expect(find.text('SeaBank'), findsNothing);
      expect(find.text('Konfirmasi'), findsNothing);
      await tester.tap(find.text('Transfer Bank'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi'), findsNothing);
      await tester.tap(find.text('SeaBank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konfirmasi'));
      await tester.pumpAndSettle();
      expect(find.text('No. Rek/Virtual Account'), findsOneWidget);
      expect(find.text('7820 8227 3013 438'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Salin'), findsOneWidget);
      expect(WalletService.saldo, balance);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(WalletService.saldo, balance);
      expect(WalletService.transactions, same(transactions));
    }

    await tester.tap(find.text('Transfer Bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bank BCA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(find.text('8801 0851 2343 5656'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(WalletService.saldo, balance);
    expect(WalletService.transactions, same(transactions));

    await tester.tap(find.byTooltip('Top Up Otomatis (Midtrans)'));
    await tester.pumpAndSettle();
    expect(find.text('Nominal Top Up Midtrans Sandbox'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'authenticated bank selection opens Midtrans Payment Link nominal sheet directly',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiService.authToken = 'test-token';
    addTearDown(() => ApiService.authToken = null);

    await tester.pumpWidget(const MaterialApp(home: TopUpScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Bayar Instan (Midtrans Payment Link)'), findsNothing);

    await tester.tap(find.text('Transfer Bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bank BNI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(find.text('Nominal Top Up Midtrans Sandbox'), findsOneWidget);
    expect(
      find.text('Kanal: Bank BNI (Midtrans Payment Link)'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Bayar dengan Midtrans'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
