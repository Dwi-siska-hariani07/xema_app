import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/bank_payment_screen.dart';
import 'package:xema_app/core/midtrans_webview_screen.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/ppob_screen.dart';

void main() {
  group('Indonesian Operator Detection Tests', () {
    test('Telkomsel prefixes', () {
      final prefixes = ['0811', '0812', '0813', '0821', '0822', '0823', '0852', '0853'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}1234567'), OperatorType.telkomsel, reason: 'Failed for $p');
        expect(getOperatorName(OperatorType.telkomsel), 'Telkomsel');
      }
    });

    test('By.U prefixes', () {
      final prefixes = ['0851', '08515', '08516', '08517', '08518', '08519'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}123456'), OperatorType.byu, reason: 'Failed for $p');
      }
      expect(getOperatorName(OperatorType.byu), 'by.u');
    });

    test('IM3 / Indosat prefixes', () {
      final prefixes = ['0814', '0815', '0816', '0855', '0856', '0857', '0858'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}1234567'), OperatorType.im3, reason: 'Failed for $p');
      }
      expect(getOperatorName(OperatorType.im3), 'IM3');
    });

    test('Tri (3) prefixes', () {
      final prefixes = ['0895', '0896', '0897', '0898', '0899'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}1234567'), OperatorType.tri, reason: 'Failed for $p');
      }
      expect(getOperatorName(OperatorType.tri), 'Tri');
    });

    test('XL prefixes', () {
      final prefixes = ['0817', '0818', '0819', '0859', '0877', '0878'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}1234567'), OperatorType.xl, reason: 'Failed for $p');
      }
      expect(getOperatorName(OperatorType.xl), 'XL');
    });

    test('Axis prefixes', () {
      final prefixes = ['0831', '0832', '0833', '0838'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}1234567'), OperatorType.axis, reason: 'Failed for $p');
      }
      expect(getOperatorName(OperatorType.axis), 'Axis');
    });

    test('Smartfren prefixes', () {
      final prefixes = ['0881', '0882', '0883', '0884', '0885', '0886', '0887', '0888', '0889'];
      for (final p in prefixes) {
        expect(getOperatorFromPhoneNumber('${p}1234567'), OperatorType.smartfren, reason: 'Failed for $p');
      }
      expect(getOperatorName(OperatorType.smartfren), 'Smartfren');
    });

    test('Edge cases & Advanced normalizations (+62, 62, 0062, without 0, formatted)', () {
      // +62 and 62
      expect(getOperatorFromPhoneNumber('+628123456789'), OperatorType.telkomsel);
      expect(getOperatorFromPhoneNumber('628961234567'), OperatorType.tri);
      expect(getOperatorFromPhoneNumber('+62 851 5555 1234'), OperatorType.byu);

      // 0062 international IDD prefix
      expect(getOperatorFromPhoneNumber('00628123456789'), OperatorType.telkomsel);
      expect(getOperatorFromPhoneNumber('00628961234567'), OperatorType.tri);

      // Numbers without leading 0 (e.g. 812..., 851..., 895...)
      expect(getOperatorFromPhoneNumber('8123456789'), OperatorType.telkomsel);
      expect(getOperatorFromPhoneNumber('85155551234'), OperatorType.byu);
      expect(getOperatorFromPhoneNumber('8961234567'), OperatorType.tri);
      expect(getOperatorFromPhoneNumber('8381234567'), OperatorType.axis);
      expect(getOperatorFromPhoneNumber('8171234567'), OperatorType.xl);
      expect(getOperatorFromPhoneNumber('8811234567'), OperatorType.smartfren);

      // Formatted numbers with parentheses, hyphens, and whitespace
      expect(getOperatorFromPhoneNumber('(0812) 345-6789'), OperatorType.telkomsel);
      expect(getOperatorFromPhoneNumber('(812) 345-6789'), OperatorType.telkomsel);
      expect(getOperatorFromPhoneNumber(' 0818 123 456 '), OperatorType.xl);

      // 3-digit unambiguous early detection
      expect(getOperatorFromPhoneNumber('089'), OperatorType.tri);
      expect(getOperatorFromPhoneNumber('083'), OperatorType.axis);
      expect(getOperatorFromPhoneNumber('088'), OperatorType.smartfren);
      expect(getOperatorFromPhoneNumber('087'), OperatorType.xl);
      expect(getOperatorFromPhoneNumber('082'), OperatorType.telkomsel);

      // Fallbacks and unknowns
      expect(getOperatorFromPhoneNumber(''), OperatorType.telkomsel);
      expect(getOperatorFromPhoneNumber('08'), OperatorType.unknown);
      expect(getOperatorFromPhoneNumber('0800123456'), OperatorType.unknown);
      expect(getOperatorFromPhoneNumber('021123456'), OperatorType.unknown);
      expect(getOperatorName(OperatorType.unknown), 'Telkomsel');
    });
  });

  group('Operator Logo Widgets & Assets from Figma', () {
    test('Operator asset mapping matches Figma assets', () {
      expect(getOperatorAssetPath(OperatorType.telkomsel), 'assets/images/telkomsel_logo.png');
      expect(getOperatorAssetPath(OperatorType.byu), 'assets/images/logo_byu.png');
      expect(getOperatorAssetPath(OperatorType.im3), 'assets/images/logo_im3.png');
      expect(getOperatorAssetPath(OperatorType.smartfren), 'assets/images/logo_smartfren.png');
      expect(getOperatorAssetPath(OperatorType.axis), 'assets/images/logo_axis.png');
      expect(getOperatorAssetPath(OperatorType.xl), 'assets/images/logo_xl.png');
      expect(getOperatorAssetPath(OperatorType.tri), 'assets/images/logo_tri.png');
      expect(getOperatorAssetPath(OperatorType.unknown), isNull);
    });

    testWidgets('Renders all operator logos with exact Figma assets without errors', (WidgetTester tester) async {
      for (final op in OperatorType.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: buildOperatorLogoByType(op, size: 40),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final expectedAsset = getOperatorAssetPath(op);
        if (expectedAsset != null) {
          final imageFinder = find.byWidgetPredicate(
            (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == expectedAsset,
          );
          expect(imageFinder, findsOneWidget, reason: 'Failed to find asset image for $op');
        }
      }
    });

    testWidgets('Interactive operator badge updates in PulsaCatalogScreen', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PulsaCatalogScreen(phoneNumber: '08123456789'),
        ),
      );
      await tester.pumpAndSettle();

      // Initially Telkomsel logo asset is present
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/images/telkomsel_logo.png'),
        findsOneWidget,
      );

      // Clear the phone number via cancel button
      final cancelBtn = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_ClearXCircleIcon');
      expect(cancelBtn, findsOneWidget);
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();

      // Empty state defaults to Telkomsel logo asset
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/images/telkomsel_logo.png'),
        findsOneWidget,
      );

      // Tap Contact Book Icon -> sets '085189898989' (By.U)
      // Contact book icon is an Image.memory, whereas operator logo is Image.asset
      final contactBookFinder = find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage);
      expect(contactBookFinder, findsOneWidget);
      await tester.tap(contactBookFinder);
      await tester.pumpAndSettle();

      // By.U logo asset is rendered
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/images/logo_byu.png'),
        findsOneWidget,
      );
    });

    testWidgets('Interactive operator badge updates in PulsaInputScreen', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PulsaInputScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Initially empty -> placeholder and phone android icon
      expect(find.text('Masukan Nomor Handphone'), findsOneWidget);
      expect(find.byIcon(Icons.phone_android_rounded), findsOneWidget);

      // Click grey container to open keypad
      await tester.tap(find.text('Masukan Nomor Handphone'));
      await tester.pumpAndSettle();

      // Type 0895 (Tri)
      await tester.tap(find.text('0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('8'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('9'));
      await tester.pumpAndSettle();

      // At 089 early detection, Tri logo asset should already appear
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/images/logo_tri.png'),
        findsOneWidget,
      );
    });
  });

  group('PulsaKonfirmasiScreen Payment Methods', () {
    testWidgets('Displays Saldo Xema Wallet and Transfer Bank, handles bank switching', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PulsaKonfirmasiScreen(
            phoneNumber: '08123456789',
            isKuota: false,
            title: '10.000',
            badge: '10.000',
            subtitle: '',
            priceFormatted: 'Rp 11.500',
            basePrice: 11500,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check header and sections
      expect(find.text('Pulsa & Paket Data'), findsOneWidget);
      expect(find.text('08123456789'), findsNWidgets(2));
      expect(find.text('Saldo Xema Wallet'), findsOneWidget);
      expect(find.text('Transfer Bank'), findsOneWidget);
      // Default: Saldo Xema Wallet -> Admin Rp 500 -> Total Rp 12.000
      expect(find.text('Rp 500'), findsOneWidget);
      expect(find.text('Rp 12.000'), findsNWidgets(2));

      // Scroll to Transfer Bank and select it -> Admin Rp 1.500 -> Total Rp 13.000
      await tester.ensureVisible(find.text('Transfer Bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfer Bank'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 1.500'), findsOneWidget);
      expect(find.text('Rp 13.000'), findsNWidgets(2));

      // Bank options appear
      await tester.ensureVisible(find.text('Bank BCA'));
      expect(find.text('Bank BCA'), findsOneWidget);
      expect(find.text('Bank Mandiri'), findsOneWidget);
      expect(find.text('Bank BRI'), findsOneWidget);
      expect(find.text('Bank BNI'), findsOneWidget);
      expect(find.text('Bank BSI'), findsOneWidget);
      expect(find.text('Bank CIMB Niaga'), findsOneWidget);
      expect(find.text('Bank Permata'), findsOneWidget);
      expect(find.text('SeaBank'), findsOneWidget);

      // Switch to Mandiri
      await tester.tap(find.text('Bank Mandiri'));
      await tester.pumpAndSettle();

      // Switch back to Saldo Xema Wallet -> Admin Rp 500
      await tester.ensureVisible(find.text('Saldo Xema Wallet'));
      await tester.tap(find.text('Saldo Xema Wallet'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 500'), findsOneWidget);

      // Bank options should no longer be visible
      expect(find.text('Bank Mandiri'), findsNothing);

      // Select E-Wallet -> Admin Rp 1.000 -> Total Rp 12.500
      await tester.ensureVisible(find.text('E-Wallet & Uang Elektronik'));
      await tester.tap(find.text('E-Wallet & Uang Elektronik'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 1.000'), findsOneWidget);
      expect(find.text('Rp 12.500'), findsNWidgets(2));

      // E-Wallet options appear
      expect(find.text('GoPay'), findsOneWidget);
      expect(find.text('DANA'), findsOneWidget);
      expect(find.text('OVO'), findsWidgets);
      expect(find.text('ShopeePay'), findsOneWidget);

      // Switch to DANA
      await tester.tap(find.text('DANA'));
      await tester.pumpAndSettle();
    });

    testWidgets('Transfers chosen bank method to Menunggu Pembayaran screen without Midtrans UI clutter', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PulsaKonfirmasiScreen(
            phoneNumber: '08123456789',
            isKuota: false,
            title: '10.000',
            badge: '10.000',
            subtitle: '',
            priceFormatted: 'Rp 11.500',
            basePrice: 11500,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select Transfer Bank -> Bank Mandiri
      await tester.ensureVisible(find.text('Transfer Bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfer Bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bank Mandiri'));
      await tester.pumpAndSettle();

      // Click "Konfirmasi"
      await tester.ensureVisible(find.text('Konfirmasi'));
      await tester.tap(find.text('Konfirmasi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Navigated to BankPaymentInstructionScreen with clean Menunggu Pembayaran UI
      expect(find.byType(BankPaymentInstructionScreen), findsOneWidget);
      final bankScreen = tester.widget<BankPaymentInstructionScreen>(
        find.byType(BankPaymentInstructionScreen),
      );
      expect(bankScreen.paymentMethodLabel, 'Transfer Bank Mandiri');
      expect(bankScreen.adminFee, 1500);
      expect(find.text('Menunggu Pembayaran'), findsNWidgets(2));
      expect(find.text('Nomor Virtual Account'), findsOneWidget);
      expect(find.text('Buka Halaman Checkout Midtrans'), findsNothing);
      expect(find.text('Midtrans Sandbox'), findsNothing);
      expect(find.text('Saya Sudah Transfer / Konfirmasi'), findsNothing);
    });

    testWidgets('Transfers chosen e-wallet method with E-Wallet fee 1000 and auto-completes when backend marks success', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PulsaKonfirmasiScreen(
            phoneNumber: '085189898989',
            isKuota: false,
            title: '20.000',
            badge: '20.000',
            subtitle: '',
            priceFormatted: 'Rp 21.500',
            basePrice: 21500,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select E-Wallet -> GoPay (Admin fee Rp 1.000)
      await tester.ensureVisible(find.text('E-Wallet & Uang Elektronik'));
      await tester.tap(find.text('E-Wallet & Uang Elektronik'));
      await tester.pumpAndSettle();

      // Tap GoPay
      await tester.tap(find.text('GoPay'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 1.000'), findsOneWidget);

      // Click "Konfirmasi"
      await tester.ensureVisible(find.text('Konfirmasi'));
      await tester.tap(find.text('Konfirmasi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Navigated to BankPaymentInstructionScreen with GoPay clean E-Wallet copy
      expect(find.byType(BankPaymentInstructionScreen), findsOneWidget);
      final bankScreen = tester.widget<BankPaymentInstructionScreen>(
        find.byType(BankPaymentInstructionScreen),
      );
      expect(bankScreen.paymentMethodLabel, 'E-Wallet GoPay');
      expect(bankScreen.adminFee, 1000);
      expect(find.text('ID Pembayaran / Referensi'), findsOneWidget);
      expect(find.text('Kode Pembayaran Bank'), findsNothing);
      expect(find.text('Buka Halaman Checkout Midtrans'), findsNothing);
    });

    testWidgets('Polling status transitions automatically from Menunggu Pembayaran to BuktiTransaksiPulsaScreen and Riwayat', (WidgetTester tester) async {
      WalletService.reset();
      var pollCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: BankPaymentInstructionScreen(
            transactionType: 'pulsa',
            title: '10rb',
            targetNumber: '085189898989',
            providerName: 'by.U',
            paymentMethodLabel: 'E-Wallet GoPay',
            channelCode: 'gopay',
            baseAmount: 12500,
            adminFee: 1000,
            initialTransactionId: 99,
            redirectToInboxOnSuccess: false,
            pollInterval: const Duration(milliseconds: 150),
            statusChecker: (_) async {
              pollCalls++;
              return pollCalls >= 2 ? 'success' : 'pending';
            },
            successReceiptBuilder: (_) => const BuktiTransaksiPulsaScreen(
              phoneNumber: '085189898989',
              isKuota: false,
              title: '10rb',
              badge: 'Instan',
              priceFormatted: 'Rp12.500',
              totalFormatted: 'Rp 13.500',
              paymentMethod: 'E-Wallet GoPay',
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Menunggu Pembayaran'), findsNWidgets(2));
      expect(find.byType(BuktiTransaksiPulsaScreen), findsNothing);

      // Poll 1 -> still pending
      await tester.pump(const Duration(milliseconds: 160));
      await tester.pump();
      expect(pollCalls, 1);
      expect(find.byType(BuktiTransaksiPulsaScreen), findsNothing);

      // Poll 2 -> status becomes success -> automatically opens BuktiTransaksiPulsaScreen
      await tester.pump(const Duration(milliseconds: 160));
      await tester.pumpAndSettle();
      expect(pollCalls, 2);
      expect(find.byType(BuktiTransaksiPulsaScreen), findsOneWidget);
      expect(find.text('E-Wallet GoPay'), findsOneWidget);
      expect(
        WalletService.transactionsNotifier.value.first['items'].first['title'],
        contains('085189898989'),
      );
    });

    testWidgets(
        'Auto-opens Midtrans Snap gateway URL when provided and transitions to BuktiTransaksiPulsaScreen after checkout returns',
        (WidgetTester tester) async {
      WalletService.reset();
      String? openedUrl;
      var pollCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: BankPaymentInstructionScreen(
            transactionType: 'pulsa',
            title: '10.000',
            targetNumber: '082273013438',
            providerName: 'Telkomsel',
            paymentMethodLabel: 'Transfer Bank BCA',
            channelCode: 'bca',
            baseAmount: 10000,
            adminFee: 1500,
            displayTotalAmount: 8500,
            initialTransactionId: 120,
            initialGatewayUrl:
                'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-pulsa-120',
            openMidtransGatewayOnInit: true,
            preferMidtransSnapLink: true,
            redirectToInboxOnSuccess: false,
            gatewayLauncher: (context, url) async {
              openedUrl = url;
              return true;
            },
            statusChecker: (_) async {
              pollCalls++;
              return 'success';
            },
            successReceiptBuilder: (_) => const BuktiTransaksiPulsaScreen(
              phoneNumber: '082273013438',
              isKuota: false,
              title: '10.000',
              badge: 'Instan',
              priceFormatted: 'Rp 10.000',
              totalFormatted: 'Rp 8.500',
              paymentMethod: 'Transfer Bank BCA',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        openedUrl,
        'https://app.sandbox.midtrans.com/snap/v4/redirection/snap-pulsa-120',
      );
      expect(pollCalls, 1);
      expect(find.byType(BuktiTransaksiPulsaScreen), findsOneWidget);
      expect(find.text('Rp 8.500'), findsWidgets);
    });

    testWidgets(
        'Manual gateway mode shows Bayar dengan Midtrans & Simulator buttons without auto-opening',
        (WidgetTester tester) async {
      WalletService.reset();
      String? openedUrl;

      await tester.pumpWidget(
        MaterialApp(
          home: BankPaymentInstructionScreen(
            transactionType: 'pulsa',
            title: '10.000',
            targetNumber: '082273013438',
            providerName: 'Telkomsel',
            paymentMethodLabel: 'Transfer Bank BCA',
            channelCode: 'bca',
            baseAmount: 10000,
            adminFee: 1500,
            displayTotalAmount: 8500,
            initialTransactionId: 121,
            initialGatewayUrl:
                'https://app.sandbox.midtrans.com/payment-links/pl-test-121',
            openMidtransGatewayOnInit: false,
            gatewayLauncher: (context, url) async {
              openedUrl = url;
              return false;
            },
            statusChecker: (_) async => 'pending',
            successReceiptBuilder: (_) => const BuktiTransaksiPulsaScreen(
              phoneNumber: '082273013438',
              isKuota: false,
              title: '10.000',
              badge: 'Instan',
              priceFormatted: 'Rp 10.000',
              totalFormatted: 'Rp 8.500',
              paymentMethod: 'Transfer Bank BCA',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tidak langsung loncat ke gateway & tidak menampilkan nomor VA dummy lokal
      expect(openedUrl, isNull);
      expect(find.text('Nomor Virtual Account'), findsNothing);
      expect(find.text('Bayar dengan Midtrans'), findsOneWidget);
      expect(find.text('Buka Simulator Midtrans (Uji Coba)'), findsOneWidget);

      await tester.ensureVisible(find.text('Bayar dengan Midtrans'));
      await tester.tap(find.text('Bayar dengan Midtrans'));
      await tester.pumpAndSettle();
      expect(
        openedUrl,
        'https://app.sandbox.midtrans.com/payment-links/pl-test-121',
      );

      await tester.ensureVisible(find.text('Buka Simulator Midtrans (Uji Coba)'));
      await tester.tap(find.text('Buka Simulator Midtrans (Uji Coba)'));
      await tester.pumpAndSettle();
      expect(openedUrl, 'https://simulator.sandbox.midtrans.com/bca/va/index');
    });

    testWidgets(
        'Settling gateway payment via Cek Status Pembayaran switches directly to Inbox tab by default',
        (WidgetTester tester) async {
      WalletService.reset();

      await tester.pumpWidget(
        MaterialApp(
          home: BankPaymentInstructionScreen(
            transactionType: 'pulsa',
            title: '10.000',
            targetNumber: '082273013438',
            providerName: 'Telkomsel',
            paymentMethodLabel: 'Transfer Bank BCA',
            channelCode: 'bca',
            baseAmount: 10000,
            adminFee: 1500,
            initialTransactionId: 122,
            initialGatewayUrl:
                'https://app.sandbox.midtrans.com/payment-links/pl-test-122',
            openMidtransGatewayOnInit: false,
            preferMidtransSnapLink: true,
            statusChecker: (_) async => 'success',
            inboxBuilder: (_) => const Scaffold(key: Key('inbox-tab-target')),
            successReceiptBuilder: (_) => const SizedBox.shrink(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Cek Status Pembayaran'));
      await tester.tap(find.text('Cek Status Pembayaran'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('inbox-tab-target')), findsOneWidget);
      expect(find.byType(BankPaymentInstructionScreen), findsNothing);
    });

    test('MidtransWebViewScreen handles non-HTTP schemes, intent fallback URLs, and DANA finish URLs', () {
      expect(MidtransWebViewScreen.isNonHttpScheme('dana://pay?ref=123'), isTrue);
      expect(MidtransWebViewScreen.isNonHttpScheme('intent://pay#Intent;end'), isTrue);
      expect(MidtransWebViewScreen.isNonHttpScheme('xema://payment/finish'), isTrue);
      expect(
        MidtransWebViewScreen.isNonHttpScheme(
          'https://simulator.sandbox.midtrans.com/dana/payment-pin?referenceId=abc',
        ),
        isFalse,
      );

      final fallback = MidtransWebViewScreen.extractFallbackHttpUri(
        'intent://dana/pay#Intent;scheme=dana;S.browser_fallback_url=https%3A%2F%2Fsimulator.sandbox.midtrans.com%2Fdana%2Fpayment-pin%3FreferenceId%3Dabc123;end',
      );
      expect(
        fallback.toString(),
        'https://simulator.sandbox.midtrans.com/dana/payment-pin?referenceId=abc123',
      );

      expect(
        MidtransWebViewScreen.isFinishUrl(
          'https://xema.local/payment/finish?order_id=XM-1&transaction_status=settlement',
        ),
        isTrue,
      );
      expect(
        MidtransWebViewScreen.isFinishUrl(
          'https://simulator.sandbox.midtrans.com/dana/payment-pin?referenceId=abc',
        ),
        isFalse,
      );
      expect(
        MidtransWebViewScreen.simulatorUrlForChannel('indomaret'),
        'https://simulator.sandbox.midtrans.com/indomaret/phoenix/index',
      );
      expect(
        MidtransWebViewScreen.simulatorUrlForChannel('alfamart'),
        'https://simulator.sandbox.midtrans.com/alfamart/index',
      );
      expect(
        MidtransWebViewScreen.isIndomaretSimulatorUrl(
          'https://simulator.sandbox.midtrans.com/indomaret/phoenix/index',
        ),
        isTrue,
      );
      final fillJs = MidtransWebViewScreen.buildIndomaretMerchantFillJs('G987654321');
      expect(fillJs, contains('product_code'));
      expect(fillJs, contains('"G987654321"'));
      expect(fillJs, isNot(contains('#payment_code')));
      expect(fillJs, isNot(contains('[name="payment_code"]')));
    });
  });
}
