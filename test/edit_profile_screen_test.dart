import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/edit_profile_screen.dart';

void main() {
  testWidgets(
      'EditProfileScreen shows empty KTP placeholder and gray KTP preview when KTP is unset',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    WalletService.reset();
    WalletService.setUserProfile(
      name: 'Liandess',
      email: 'anisaliandes@gmail.com',
      phone: '082273013438',
    );
    addTearDown(WalletService.reset);

    await tester.pumpWidget(const MaterialApp(home: EditProfileScreen()));
    await tester.pumpAndSettle();

    expect(find.text('3201 2345 6789 0001'), findsNothing);
    expect(find.text('Belum diisi'), findsNWidgets(2));
    expect(find.text('NIK : Belum diisi'), findsOneWidget);
  });
}
