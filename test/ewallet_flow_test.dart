import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/ewallet_screen.dart';

void main() {
  setUp(() => WalletService.reset());

  testWidgets('All 4 E-Wallets are accessible and GoPay flow updates saldo',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final initialSaldo = WalletService.saldo;

    await tester.pumpWidget(
      const MaterialApp(
        home: EwalletScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DANA'), findsOneWidget);
    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('ShopeePay'), findsOneWidget);
    expect(find.text('Xema'), findsOneWidget);

    await tester.tap(find.text('GoPay'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('Nomor Handphone / Tujuan'), findsOneWidget);

    // Input nomor tujuan: 081234567890 via keypad
    for (final digit in '081234567890'.split('')) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }

    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    // Layar nominal GoPay
    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('Masukan Nominal'), findsOneWidget);

    await tester.tap(find.text('Masukan Nominal'));
    await tester.pump();
    // Buka keypad dengan klik box Rp
    await tester.tap(find.text('Rp'));
    await tester.pumpAndSettle();

    for (final digit in '50000'.split('')) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    // Layar konfirmasi GoPay
    expect(find.text('Konfirmasi Transaksi'), findsOneWidget);
    expect(find.text('GoPay'), findsWidgets);
    expect(find.text('Rp 500'), findsOneWidget);
    expect(find.text('Rp 50.500'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    // PIN default: 123456
    expect(find.text('Konfirmasi PIN'), findsOneWidget);
    for (final digit in '123456'.split('')) {
      await tester.tap(find.text(digit).first);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Layar struk dinamis GoPay
    expect(find.text('SUKSES!'), findsOneWidget);
    expect(find.text('Top Up GoPay'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    expect(WalletService.saldo, initialSaldo - 50500);
  });

  testWidgets('Xema E-Wallet has Gratis admin fee',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: EwalletScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Xema'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    for (final digit in '081234567890'.split('')) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rp'));
    await tester.pumpAndSettle();
    for (final digit in '25000'.split('')) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(find.text('Gratis'), findsOneWidget);
    expect(find.text('Rp 25.000'), findsWidgets);
  });
}
