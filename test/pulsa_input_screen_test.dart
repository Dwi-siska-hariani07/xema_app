import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/ppob_screen.dart';

void main() {
  testWidgets('PulsaInputScreen empty initial, toggle grey box, keypad and laptop keyboard test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PulsaInputScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Initial State: nomor kosong, placeholder muncul
    expect(find.text('Masukan Nomor Handphone'), findsOneWidget);
    // Keypad belum muncul (tidak ada tombol backspace keypad)
    expect(find.byIcon(Icons.backspace_outlined), findsNothing);

    // 2. Klik Kotak Abu-Abu -> Keypad muncul
    await tester.tap(find.text('Masukan Nomor Handphone'));
    await tester.pumpAndSettle();

    // Sekarang tombol keypad muncul
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // 3. Ketik angka pakai On-Screen Keypad HP
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('081'), findsOneWidget);

    // 4. Input via Keyboard Laptop / PC (HardwareKeyboard)
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2, character: '2');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3, character: '3');
    await tester.pumpAndSettle();
    expect(find.text('08123'), findsOneWidget);

    // 5. Backspace via Keyboard Laptop
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(find.text('0812'), findsOneWidget);

    // 6. Klik tombol Ceklis / Submit saat digit belum cukup -> diblokir & tampil 'Nomor tidak valid'
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(PulsaCatalogScreen), findsNothing);
    expect(find.text('Nomor tidak valid'), findsWidgets);

    // Lengkapi ke 12 digit Telkomsel (081234567890) -> Pindah ke Catalog Screen
    const remainingDigits = <(LogicalKeyboardKey, String)>[
      (LogicalKeyboardKey.digit3, '3'),
      (LogicalKeyboardKey.digit4, '4'),
      (LogicalKeyboardKey.digit5, '5'),
      (LogicalKeyboardKey.digit6, '6'),
      (LogicalKeyboardKey.digit7, '7'),
      (LogicalKeyboardKey.digit8, '8'),
      (LogicalKeyboardKey.digit9, '9'),
      (LogicalKeyboardKey.digit0, '0'),
    ];
    for (final (key, ch) in remainingDigits) {
      await tester.sendKeyEvent(key, character: ch);
    }
    await tester.pumpAndSettle();
    expect(find.text('081234567890'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(PulsaCatalogScreen), findsOneWidget);
    expect(find.text('+1.000'), findsWidgets);
    expect(find.text('+2.500'), findsWidgets);
    expect(find.text('+5.000'), findsWidgets);
    expect(find.text('+10.000'), findsWidgets);
    expect(find.text('3 hari'), findsNothing);

    // 7. Di PulsaCatalogScreen: Kotak abu-abu nomor HP bisa diklik & diedit
    expect(find.text('081234567890'), findsOneWidget);
    // Klik kotak abu-abu nomor di katalog
    await tester.tap(find.text('081234567890'));
    await tester.pumpAndSettle();

    // Keypad muncul di katalog
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);

    // Ketik angka ke-13 (melebihi batas Telkomsel 12 digit) -> tampil 'Nomor tidak valid' & transaksi diblokir
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    expect(find.text('0812345678909'), findsOneWidget);
    expect(find.text('Nomor tidak valid'), findsOneWidget);

    await tester.tap(find.text('10rb'));
    await tester.pumpAndSettle();
    expect(find.byType(PulsaKonfirmasiScreen), findsNothing);
    expect(find.text('Nomor tidak valid'), findsWidgets);
  });

  testWidgets('PulsaKonfirmasiScreen shows promo discount in Detail Transaksi',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PulsaKonfirmasiScreen(
          phoneNumber: '08123456789',
          isKuota: false,
          title: '10rb',
          badge: '+1.000',
          subtitle: '',
          priceFormatted: 'Rp10.000',
          basePrice: 10000,
          initialDiscountPercent: 30,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Diskon Promo (30%)'), findsOneWidget);
    expect(find.text('-Rp 3.000'), findsOneWidget);
    expect(find.text('Rp 7.500'), findsNWidgets(2));
    expect(find.text('Xema Poin Didapat'), findsOneWidget);
    expect(find.text('+1.000 Poin'), findsOneWidget);
  });

  testWidgets('PulsaKonfirmasiScreen Paket Data shows earned Xema points tier',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PulsaKonfirmasiScreen(
          phoneNumber: '082273013438',
          isKuota: true,
          title: '12 GB',
          badge: '12 GB',
          subtitle: 'Berlaku untuk 30 hari',
          priceFormatted: 'Rp 50.000',
          basePrice: 50000,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Xema Poin Didapat'), findsOneWidget);
    expect(find.text('+5.000 Poin'), findsOneWidget);
  });
}
