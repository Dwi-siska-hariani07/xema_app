import 'package:flutter_test/flutter_test.dart';

import 'package:xema_app/main.dart';
import 'package:xema_app/onboarding_screen.dart';
import 'package:xema_app/splash_screen.dart';

void main() {
  testWidgets('App launches with SplashScreen and transitions to OnboardingScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    // Tunggu timer SplashScreen (3 detik) + transisi ke OnboardingScreen
    await tester.pump(const Duration(milliseconds: 3100));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
