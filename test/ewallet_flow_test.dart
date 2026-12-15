import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/core/xema_pin_view.dart';
import 'package:xema_app/ewallet_screen.dart';

void main() {
  setUp(() => WalletService.reset());

  test('Name masking uses xxx pattern and 10x free admin fee quota works', () {
    expect(WalletService.maskNameWithX('annisa'), 'annxxx');
    expect(WalletService.maskNameWithX('Annisa Liandes'), 'Annxxx Liaxxxx');

    expect(WalletService.remainingFreeAdminQuota, 10);
    expect(WalletService.calculateEwalletAdminFee(), 0);
    expect(WalletService.calculateBankTransferAdminFee(), 0);

    WalletService.usedFreeAdminCountNotifier.value = 10;
    expect(WalletService.remainingFreeAdminQuota, 0);
    expect(WalletService.calculateEwalletAdminFee(), 500);
    expect(WalletService.calculateBankTransferAdminFee(), 2000);
  });

  testWidgets(
      'E-Wallet preserves Figma icons, has no min nominal, no Ubah button, popup confirm & 10x free admin',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    WalletService.setUserProfile(name: 'Annisa Liandes');
    WalletService.saldoNotifier.value = 500000;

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

    await tester.tap(find.text('DANA'));
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();

    // Validasi nomor terlalu pendek (<10 digit)
    await tester.enterText(find.byType(TextField), '08123');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('minimal 10 digit'), findsOneWidget);

    // Validasi prefix operator tidak dikenal -> "Nomor ini tidak ditemukan"
    await tester.enterText(find.byType(TextField), '08001234567');
    await tester.pumpAndSettle();
    expect(find.text('Nomor ini tidak ditemukan'), findsOneWidget);

    // Telkomsel 0812 maksimal 12 digit -> 13 digit (kelebihan) tampil "Nomor ini tidak ditemukan"
    await tester.enterText(find.byType(TextField), '0812345678901');
    await tester.pumpAndSettle();
    expect(find.text('Nomor ini tidak ditemukan'), findsOneWidget);

    // Tri 0895 mendukung sampai 13 digit (tidak perlu terdaftar dulu di DB)
    await tester.enterText(find.byType(TextField), '0895123456789');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nama penerima: '), findsOneWidget);

    // Tri 0895 lebih dari 13 digit (14 digit) -> "Nomor ini tidak ditemukan"
    await tester.enterText(find.byType(TextField), '08951234567890');
    await tester.pumpAndSettle();
    expect(find.text('Nomor ini tidak ditemukan'), findsOneWidget);

    // Input nomor valid & terdaftar -> otomatis kenali nama & samarkan dengan xxx
    await tester.enterText(find.byType(TextField), '085189898989');
    await tester.pumpAndSettle();
    expect(find.text('Nama penerima: Annxxx Liaxxxx'), findsOneWidget);

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    // Layar Nominal: Icon person_outline_rounded asli terjaga, hanya Xema, tanpa Ubah, tanpa min nominal
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Xema'), findsOneWidget);
    expect(find.text('Rp 500.000,00'), findsOneWidget);

    // Tes nominal kecil (misal 2.000) tetap diperbolehkan karena tidak ada minimal transfer
    await tester.enterText(find.byType(TextField), '2000');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    // Popup konfirmasi muncul langsung di atas layar
    expect(find.text('Konfirmasi Transaksi'), findsOneWidget);
    expect(find.text('Gratis (Sisa 10/10x)'), findsOneWidget);
    expect(find.text('Rp 2.000'), findsNWidgets(2));

    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi PIN'), findsOneWidget);
    for (final digit in '123456'.split('')) {
      await tester.tap(find.text(digit).first);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('SUKSES!'), findsOneWidget);
    expect(find.text('Keterangan: Top Up DANA'), findsOneWidget);
    expect(find.text('Annxxx Liaxxxx'), findsOneWidget);
    expect(WalletService.saldo, 498000);
    expect(WalletService.remainingFreeAdminQuota, 9);
  });

  testWidgets('Wrong PIN 3 times shows error message and blocks account',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: XemaPinView(
          onBack: () {},
          onPinSuccess: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> enterWrongPin() async {
      for (final digit in '999999'.split('')) {
        await tester.tap(find.text(digit).last);
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
    }

    await enterWrongPin();
    expect(find.textContaining('PIN Anda salah (1/3)'), findsOneWidget);
    expect(WalletService.isPinBlockedNotifier.value, isFalse);

    await enterWrongPin();
    expect(find.textContaining('PIN Anda salah (2/3)'), findsOneWidget);
    expect(WalletService.isPinBlockedNotifier.value, isFalse);

    await enterWrongPin();
    expect(WalletService.isPinBlockedNotifier.value, isTrue);
    expect(find.text('Akun Diblokir Sementara'), findsOneWidget);
    expect(find.text('Verifikasi Akun Ulang'), findsOneWidget);
  });
}
