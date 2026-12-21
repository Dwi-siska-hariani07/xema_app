import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/reset_password_screen.dart';

void main() {
  testWidgets(
      'ResetPasswordScreen matches Figma controls and shows Reset Successfull popup',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ResetPasswordScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Use at least 6 characters strong password'), findsOneWidget);
    expect(find.text('Enter new password'), findsOneWidget);
    expect(find.text('Re enter password'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'secret123');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Successfull'), findsOneWidget);
  });
}
