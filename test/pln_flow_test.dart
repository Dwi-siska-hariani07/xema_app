import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/bank_payment_screen.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/ppob_screen.dart';

void main() {
  setUp(() {
    WalletService.reset();
    ApiService.authToken = null;
  });

  testWidgets('Bayar lagi filters automatically between Token and Tagihan',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ListrikScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('PLN Token . LISA ARUNIA'), findsOneWidget);
    expect(find.text('PLN Tagihan . LI** AR*****'), findsNothing);

    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();

    expect(find.text('PLN Tagihan . LI** AR*****'), findsOneWidget);
    expect(find.text('PLN Token . LISA ARUNIA'), findsNothing);
  });

  testWidgets('ListrikScreen validates Token 11-12 digits and Tagihan 12 digits',
      (WidgetTester tester) async {
    var inquiryCalled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: ListrikScreen(
          inquiryHandler: ({required idpel, required tipeLayanan}) async {
            inquiryCalled = true;
            return PlnInquiryResult(
              success: true,
              idpel: idpel,
              namaPelangganMasked: 'LI** AR****',
              tipeLayanan: tipeLayanan,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('20.000'));
    await tester.pumpAndSettle();

    expect(inquiryCalled, isFalse);
    expect(
      find.text('Nomor Meter Token harus berupa 11–12 digit angka.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLN Tagihan . LI** AR*****'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(inquiryCalled, isFalse);
    expect(
      find.text('IDPEL Tagihan harus berupa 12 digit angka.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Full PLN Token with Saldo Xema Wallet (Admin Rp500) -> PIN -> instant 20-digit Bukti Transaksi',
      (WidgetTester tester) async {
    final initialSaldo = WalletService.saldo;
    String? capturedMethod;

    await tester.pumpWidget(
      MaterialApp(
        home: ListrikScreen(
          inquiryHandler: ({required idpel, required tipeLayanan}) async {
            return PlnInquiryResult(
              success: true,
              idpel: idpel,
              namaPelangganMasked: 'LI** AR****',
              tarifDaya: 'R1/900',
              tipeLayanan: tipeLayanan,
            );
          },
          checkoutHandler: ({
            required idpel,
            required tipeLayanan,
            nominal,
            paymentMethod,
            channel,
          }) async {
            capturedMethod = paymentMethod;
            return PlnCheckoutResult(
              success: true,
              orderId: 'XEMA-PLN-WALLET-001',
              idpel: idpel,
              tipeLayanan: tipeLayanan,
              nominal: nominal ?? 49000,
              adminBank: 500,
              totalBayar: (nominal ?? 49000) + 500,
              status: 'SUCCESS',
              tokenStroom: '1111 2222 3333 4444 5555',
              nomorReferensi: '88776655443',
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('45994543223'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50.000'));
    await tester.pumpAndSettle();

    expect(find.byType(PembayaranListrikScreen), findsOneWidget);
    expect(find.text('Metode Pembayaran'), findsOneWidget);
    expect(find.text('LI** AR****'), findsOneWidget);
    expect(find.text('Rp500'), findsOneWidget);
    expect(find.text('Rp 49.500'), findsNWidgets(2));

    await tester.tap(find.text('Bayar'));
    await tester.pumpAndSettle();
    expect(find.byType(PinPlnScreen), findsOneWidget);

    for (final digit in const ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(capturedMethod, 'Saldo Xema Wallet');
    expect(find.byType(BuktiTransaksiScreen), findsOneWidget);
    expect(find.text('Bukti Transaksi'), findsOneWidget);
    expect(find.text('1111 2222 3333 4444'), findsOneWidget);
    expect(find.text('5555'), findsOneWidget);
    expect(find.text('Rp 500'), findsOneWidget);
    expect(WalletService.saldo, initialSaldo - 49500);
  });

  testWidgets(
      'Full PLN Token with Transfer Bank skips PIN, updates Admin Rp1.500, opens VA Menunggu Pembayaran and settles',
      (WidgetTester tester) async {
    final initialSaldo = WalletService.saldo;
    String? capturedMethod;
    String? capturedChannel;

    await tester.pumpWidget(
      MaterialApp(
        home: ListrikScreen(
          inquiryHandler: ({required idpel, required tipeLayanan}) async {
            return PlnInquiryResult(
              success: true,
              idpel: idpel,
              namaPelangganMasked: 'LI** AR****',
              tarifDaya: 'R1/900',
              tipeLayanan: tipeLayanan,
            );
          },
          checkoutHandler: ({
            required idpel,
            required tipeLayanan,
            nominal,
            paymentMethod,
            channel,
          }) async {
            capturedMethod = paymentMethod;
            capturedChannel = channel;
            return PlnCheckoutResult(
              success: true,
              orderId: 'XEMA-PLN-BANK-001',
              idpel: idpel,
              tipeLayanan: tipeLayanan,
              nominal: nominal ?? 49000,
              adminBank: 1500,
              totalBayar: (nominal ?? 49000) + 1500,
              status: 'PENDING',
              nomorReferensi: '77665544332',
            );
          },
          statusFetcher: (orderId) async => PlnStatusResult(
            orderId: orderId,
            status: 'SUCCESS',
            tokenStroom: '9999 8888 7777 6666 5555',
            nomorReferensi: '77665544332',
            nominal: 49000,
            adminBank: 1500,
            totalBayar: 50500,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('45994543223'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50.000'));
    await tester.pumpAndSettle();

    // Switch payment method to Transfer Bank -> Bank Mandiri (Admin Rp1.500 -> Total Rp 50.500)
    await tester.ensureVisible(find.text('Transfer Bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transfer Bank'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bank Mandiri'));
    await tester.tap(find.text('Bank Mandiri'));
    await tester.pumpAndSettle();

    expect(find.text('Rp1.500'), findsOneWidget);
    expect(find.text('Rp 50.500'), findsNWidgets(2));

    BankPaymentInstructionScreen.debugInboxBuilder =
        (_) => const Scaffold(key: Key('pln-inbox-target'));
    addTearDown(() => BankPaymentInstructionScreen.debugInboxBuilder = null);

    // Tap Bayar -> skips PinPlnScreen and opens BankPaymentInstructionScreen
    await tester.tap(find.text('Bayar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(capturedMethod, 'Transfer Bank Mandiri');
    expect(capturedChannel, 'mandiri');
    expect(find.byType(PinPlnScreen), findsNothing);
    expect(find.byType(BankPaymentInstructionScreen), findsOneWidget);
    expect(find.text('Nomor Virtual Account'), findsOneWidget);

    // Wait 3s poll -> settles directly to Inbox without deducting Xema saldo
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pln-inbox-target')), findsOneWidget);
    expect(find.byType(BankPaymentInstructionScreen), findsNothing);
    expect(WalletService.saldo, initialSaldo);
  });

  testWidgets(
      'Full PLN Tagihan with E-Wallet GoPay updates Admin Rp1.000, uses ID Pembayaran and settles to Transaksi Sukses',
      (WidgetTester tester) async {
    String? capturedMethod;

    await tester.pumpWidget(
      MaterialApp(
        home: ListrikScreen(
          inquiryHandler: ({required idpel, required tipeLayanan}) async {
            return PlnInquiryResult(
              success: true,
              idpel: idpel,
              namaPelangganMasked: 'LI** AR*****',
              tarifDaya: 'R1/900',
              tipeLayanan: tipeLayanan,
              periodeTagihan: 'SEP/26',
              jumlahLembar: 1,
              nominalTagihan: 300000,
              denda: 0,
              adminBank: 1500,
              totalBayar: 301500,
            );
          },
          checkoutHandler: ({
            required idpel,
            required tipeLayanan,
            nominal,
            paymentMethod,
            channel,
          }) async {
            capturedMethod = paymentMethod;
            return PlnCheckoutResult(
              success: true,
              orderId: 'XEMA-PLN-TAG-EWALLET',
              idpel: idpel,
              tipeLayanan: tipeLayanan,
              nominal: 300000,
              adminBank: 1000,
              totalBayar: 301000,
              status: 'PENDING',
              nomorReferensi: '99887766551',
            );
          },
          statusFetcher: (orderId) async => PlnStatusResult(
            orderId: orderId,
            status: 'SUCCESS',
            nomorReferensi: '99887766551',
            nominal: 300000,
            adminBank: 1000,
            totalBayar: 301000,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tagihan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('171880022135'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(find.byType(KonfirmasiPembayaranTagihanScreen), findsOneWidget);
    expect(find.text('Metode Pembayaran'), findsOneWidget);
    // Default Wallet admin Rp500 -> Total Rp 300.500
    expect(find.text('Rp500'), findsOneWidget);
    expect(find.text('Rp 300.500'), findsNWidgets(2));

    // Switch to E-Wallet -> GoPay (Admin Rp1.000 -> Total Rp 301.000)
    await tester.ensureVisible(find.text('E-Wallet & Uang Elektronik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('E-Wallet & Uang Elektronik'));
    await tester.pumpAndSettle();
    expect(find.text('Rp1.000'), findsOneWidget);
    expect(find.text('Rp 301.000'), findsNWidgets(2));

    BankPaymentInstructionScreen.debugInboxBuilder =
        (_) => const Scaffold(key: Key('pln-inbox-target'));
    addTearDown(() => BankPaymentInstructionScreen.debugInboxBuilder = null);

    await tester.tap(find.text('Bayar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(capturedMethod, 'E-Wallet GoPay');
    expect(find.byType(BankPaymentInstructionScreen), findsOneWidget);
    expect(find.text('ID Pembayaran / Referensi'), findsOneWidget);
    expect(find.text('99887766551'), findsOneWidget);

    // Wait 3s poll -> settles directly to Inbox
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pln-inbox-target')), findsOneWidget);
    expect(find.byType(BankPaymentInstructionScreen), findsNothing);
  });

  testWidgets(
      'PLN BankPaymentInstructionScreen auto-opens Midtrans Snap URL when initialOrderId and initialGatewayUrl are set',
      (WidgetTester tester) async {
    String? openedUrl;

    await tester.pumpWidget(
      MaterialApp(
        home: BankPaymentInstructionScreen(
          transactionType: 'pln',
          title: 'Token Listrik PLN',
          targetNumber: '45994543223',
          providerName: 'PLN',
          paymentMethodLabel: 'Transfer Bank BCA',
          channelCode: 'bca',
          baseAmount: 19000,
          adminFee: 1500,
          initialOrderId: 'XEMA-PLN-SNAP-OPEN',
          initialReferenceNo: '99887766553',
          initialGatewayUrl:
              'https://app.sandbox.midtrans.com/snap/v4/redirection/pln-snap-open-1',
          openMidtransGatewayOnInit: true,
          redirectToInboxOnSuccess: false,
          gatewayLauncher: (_, url) async {
            openedUrl = url;
            return true;
          },
          plnStatusChecker: (orderId) async => PlnStatusResult(
            orderId: orderId,
            status: 'SUCCESS',
            tokenStroom: '1111 2222 3333 4444 5555',
            nomorReferensi: '99887766553',
            nominal: 19000,
            adminBank: 1500,
            totalBayar: 20500,
          ),
          settledReceiptBuilder: (_, settled) => BuktiTransaksiScreen(
            meterNumber: '45994543223',
            customerName: 'LA*** AR*****',
            nominalFormatted: 'Rp 19.000',
            totalFormatted: 'Rp 20.500',
            tokenStroom: settled?.tokenStroom,
            nomorReferensi: settled?.nomorReferensi,
            adminBank: 1500,
          ),
          successReceiptBuilder: (_) => const BuktiTransaksiScreen(
            meterNumber: '45994543223',
            customerName: 'LA*** AR*****',
            nominalFormatted: 'Rp 19.000',
            totalFormatted: 'Rp 20.500',
            adminBank: 1500,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      openedUrl,
      'https://app.sandbox.midtrans.com/snap/v4/redirection/pln-snap-open-1',
    );
    expect(find.byType(BuktiTransaksiScreen), findsOneWidget);
    expect(find.text('1111 2222 3333 4444'), findsOneWidget);
    expect(find.text('5555'), findsOneWidget);
  });
}
