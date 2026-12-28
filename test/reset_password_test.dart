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

  testWidgets(
      'ResetPasswordScreen keeps proportions and stays scrollable when keyboard is open',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(() {
      tester.view.resetViewInsets();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: ResetPasswordScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField).at(0));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    final resetBtn = find.text('Reset');
    expect(resetBtn, findsOneWidget);
    expect(tester.getBottomRight(resetBtn).dy, lessThanOrEqualTo(532));
  });
}
