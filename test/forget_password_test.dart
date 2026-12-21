import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/forget_password_screen.dart';

void main() {
  testWidgets(
      'ForgetPasswordScreen accepts laptop keyboard digits, backspace, and keypad taps',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ForgetPasswordScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap kolom TextField terlebih dahulu lalu ketik lewat keyboard laptop
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit0, character: '0');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit8, character: '8');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1, character: '1');
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2, character: '2');
    await tester.pumpAndSettle();

    expect(find.text('0812'), findsOneWidget);

    // Hapus 1 digit dengan Backspace laptop
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(find.text('081'), findsOneWidget);

    // Tambah digit lewat keypad layar (on-screen)
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(find.text('0815'), findsOneWidget);
  });
}
