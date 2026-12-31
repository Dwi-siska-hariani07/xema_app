import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/beranda_screen.dart';

void main() {
  testWidgets('bottom navigation uses solid active icon only on selected tab',
      (tester) async {
    var selectedTab = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: const SizedBox.shrink(),
              bottomNavigationBar: XemaBottomNavBar(
                selectedIndex: selectedTab,
                onTabSelected: (idx) => setState(() => selectedTab = idx),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    List<String> navAssetPaths() {
      return tester
          .widgetList<Image>(find.byType(Image))
          .map((img) => img.image)
          .whereType<AssetImage>()
          .map((asset) => asset.assetName)
          .toList();
    }

    expect(navAssetPaths(), [
      'assets/icons/home_nav_icon.png',
      'assets/icons/history_nav_icon.png',
      'assets/icons/inbox_nav_icon.png',
      'assets/icons/user_nav_icon.png',
    ]);

    await tester.tap(find.text('INBOX'));
    await tester.pumpAndSettle();
    expect(selectedTab, 2);
    expect(navAssetPaths(), [
      'assets/icons/home_nav_icon_inactive.png',
      'assets/icons/history_nav_icon.png',
      'assets/icons/inbox_nav_icon_active.png',
      'assets/icons/user_nav_icon.png',
    ]);

    await tester.tap(find.text('HISTORY'));
    await tester.pumpAndSettle();
    expect(selectedTab, 1);
    expect(navAssetPaths(), [
      'assets/icons/home_nav_icon_inactive.png',
      'assets/icons/history_nav_icon_active.png',
      'assets/icons/inbox_nav_icon.png',
      'assets/icons/user_nav_icon.png',
    ]);

    await tester.tap(find.text('USER'));
    await tester.pumpAndSettle();
    expect(selectedTab, 3);
    expect(navAssetPaths(), [
      'assets/icons/home_nav_icon_inactive.png',
      'assets/icons/history_nav_icon.png',
      'assets/icons/inbox_nav_icon.png',
      'assets/icons/user_nav_icon_active.png',
    ]);
  });
}
