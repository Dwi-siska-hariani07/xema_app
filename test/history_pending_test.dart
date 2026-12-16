import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/history_screen.dart';

void main() {
  testWidgets('Laravel pending and completed transactions appear in their tabs',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiService.authToken = 'history-test';
    addTearDown(() => ApiService.authToken = null);
    addTearDown(WalletService.reset);

    final client = MockClient((request) async {
      expect(request.url.path, '/api/transactions');
      return http.Response(
          jsonEncode({
            'data': [
              {
                'title': 'Top-up uji',
                'type': 'topup',
                'status': 'PENDING',
                'total_amount': 50000
              },
              {
                'title': 'Transfer uji',
                'type': 'transfer',
                'status': 'success',
                'total_amount': 12000
              },
            ],
          }),
          200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: HistoryScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Transfer uji'), findsOneWidget);
      expect(find.text('Top-up uji'), findsNothing);

      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();
      expect(find.text('Top-up uji'), findsOneWidget);
      expect(find.text('Menunggu pembayaran'), findsOneWidget);
      expect(find.text('Transfer uji'), findsNothing);
    }, () => client);
  });
}
