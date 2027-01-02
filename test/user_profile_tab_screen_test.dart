import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/beranda_screen.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/user_profile_tab_screen.dart';

void main() {
  testWidgets(
    'UserProfileTabScreen fits header logo and Log Out above bottom navbar on 360x760 phone',
    (tester) async {
      WalletService.reset();
      WalletService.setUserProfile(
        name: 'ZAHRA PRADIZA',
        phone: '082163361537',
      );
      addTearDown(() {
        WalletService.reset();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetPadding();
      });

      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 30, bottom: 20);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const UserProfileTabScreen(),
            bottomNavigationBar: XemaBottomNavBar(
              selectedIndex: 3,
              onTabSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header logo xema_header_logo_flawless.png stays inside 360px screen width.
      final logoFinder = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'assets/images/xema_header_logo_flawless.png',
      );
      expect(logoFinder, findsOneWidget);
      final logoRect = tester.getRect(logoFinder);
      expect(logoRect.right, lessThanOrEqualTo(360.0));

      // Log Out button sits cleanly above XemaBottomNavBar without being covered.
      final logoutFinder = find.text('Log Out');
      final navFinder = find.byType(XemaBottomNavBar);
      expect(logoutFinder, findsOneWidget);
      expect(navFinder, findsOneWidget);

      final logoutRect = tester.getRect(logoutFinder);
      final navRect = tester.getRect(navFinder);
      expect(logoutRect.bottom, lessThanOrEqualTo(navRect.top));
    },
  );
}
