import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/tarik_tunai_screen.dart';

void main() {
  setUp(() {
    WalletService.reset();
  });

  test('WalletService initial saldo and cash withdrawal', () {
    expect(WalletService.saldo, 76565000.0);
    expect(WalletService.formattedSaldo, '76.565.000,00');
    expect(WalletService.transactions.length, 3);

    WalletService.withdrawCash(
      method: 'Bank BCA',
      amount: 200000,
      adminFee: 5000,
      date: '20 Nov 2026 16:30:00 WIB',
    );

    expect(WalletService.saldo, 76360000.0);
    expect(WalletService.formattedSaldo, '76.360.000,00');
    expect(WalletService.transactions.length, 4);

    final latestTx = WalletService.transactions.first['items'].first;
    expect(latestTx['title'], 'Tarik Tunai Bank BCA\nBerhasil');
    expect(latestTx['amount'], '-Rp 205.000');
    expect(latestTx['isIncome'], false);
  });

  testWidgets('TarikTunaiScreen full flow test', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: TarikTunaiScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Step 0: Pilih Metode (Hanya ATM BCA, Indomaret, Alfamart / Alfamidi)
    expect(find.text('VIA ATM'), findsOneWidget);
    expect(find.text('ATM BCA'), findsOneWidget);
    expect(find.text('Bank BSI'), findsNothing);
    expect(find.text('ATMi'), findsNothing);
    expect(find.text('VIA kasir outlet'), findsOneWidget);
    expect(find.text('Indomaret'), findsOneWidget);
    expect(find.text('Alfamart / Alfamidi'), findsOneWidget);

    // Tap 'ATM BCA'
    await tester.tap(find.text('ATM BCA'));
    await tester.pumpAndSettle();

    // Step 1: Nominal Selection (ATM BCA: 100k - 600k, Gratis admin 20x)
    expect(find.text('Sumber saldo'), findsOneWidget);
    expect(find.text('200.000'), findsOneWidget);
    expect(find.text('600.000'), findsOneWidget);
    expect(find.text('Rp 200.000'), findsOneWidget);

    // Tap nominal '200.000'
    await tester.tap(find.text('200.000'));
    await tester.pumpAndSettle();

    // Step 2: Konfirmasi Tarik Tunai
    expect(find.text('Total Pembayaran'), findsOneWidget);
    expect(find.text('Rp 200.000'), findsOneWidget);
    expect(find.text('Konfirmasi'), findsOneWidget);

    // Tap Konfirmasi
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    // Step 3: PIN screen
    expect(find.text('Konfirmasi PIN'), findsOneWidget);
    expect(find.text('Masukkan 6-digit PIN Transaksi kamu'), findsOneWidget);

    // Enter 6-digit PIN: 1, 2, 3, 4, 5, 6
    for (var digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.text(digit));
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Wait for transition to Step 4: Layar Kode Token (Pending)
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Menunggu Penarikan'), findsOneWidget);
    expect(find.text('Kode Token ATM BCA'), findsOneWidget);
    expect(find.text('Simulasi Kasir/ATM Konfirmasi'), findsOneWidget);
    // Saldo belum terpotong sebelum konfirmasi pihak ketiga
    expect(WalletService.saldo, 76565000.0);

    // Tap Simulasi Kasir/ATM Konfirmasi -> masuk Step 5: Bukti Transaksi
    await tester.tap(find.text('Simulasi Kasir/ATM Konfirmasi'));
    await tester.pumpAndSettle();

    // Step 5: Bukti Transaksi
    expect(find.text('SUKSES!'), findsOneWidget);
    expect(find.text('Tarik Tunai Dari:'), findsOneWidget);
    expect(find.text('Tarik Tunai Melalui:'), findsOneWidget);
    expect(find.text('ID Transaksi:'), findsOneWidget);
    expect(find.text('Kode Penarikan:'), findsOneWidget);
    expect(find.text('Order ID:'), findsNothing);
    expect(find.text('TOTAL'), findsOneWidget);
    expect(find.text('Rp 200.000'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);

    // Verifikasi saldo berkurang setelah konfirmasi (gratis admin 20x)
    expect(WalletService.saldo, 76365000.0);
  });
}
