import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/koin_screen.dart';

void main() {
  testWidgets('KoinScreen shows dynamic Total Poin & rupiah and blocks low points',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(WalletService.reset);

    WalletService.pointsNotifier.value = 2500;

    await tester.pumpWidget(const MaterialApp(home: KoinScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Total Poin'), findsOneWidget);
    expect(find.text('2.500'), findsOneWidget);
    expect(find.text('Rp 250,00'), findsOneWidget);
    expect(find.text('Poin Aktif Kamu:'), findsNothing);

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('KLAIM'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Poin kamu belum mencukupi'),
      findsOneWidget,
    );
  });

  testWidgets('KoinScreen redeems points via backend API and updates dynamic card',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiService.authToken = 'koin-test-token';
    addTearDown(() => ApiService.authToken = null);
    addTearDown(WalletService.reset);

    WalletService.saldoNotifier.value = 50000;
    WalletService.pointsNotifier.value = 2000000;

    final client = MockClient((request) async {
      if (request.url.path == '/api/wallet' && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'wallet': {
              'balance': 50000,
              'xema_points': 2000000,
              'gold_grams': 0,
            },
          }),
          200,
        );
      }
      if (request.url.path == '/api/wallet/redeem-points' &&
          request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['points_cost'], 100000);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'message': 'Penukaran 100.000 POIN berhasil!',
            'wallet': {
              'balance': 60000,
              'xema_points': 1900000,
              'gold_grams': 0,
            },
            'transaction': {
              'type': 'redeem_points',
              'total_amount': 10000,
            },
          }),
          201,
        );
      }
      if (request.url.path == '/api/transactions') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': [
              {
                'type': 'redeem_points',
                'title': 'Tukar 100.000 Xema Poin',
                'total_amount': 10000,
                'status': 'success',
                'created_at': '2026-12-19T17:00:00Z',
              }
            ],
          }),
          200,
        );
      }
      if (request.url.path == '/api/notifications') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': [
              {
                'title': 'Penukaran Xema Poin Berhasil',
                'body':
                    'Penukaran 100.000 Xema Poin berhasil! Saldo Rp 10.000 telah ditambahkan ke Xema Wallet.',
                'type': 'transaction',
                'is_read': false,
                'created_at': '2026-12-19T17:00:00Z',
              }
            ],
          }),
          200,
        );
      }
      return http.Response('Not Found', 404);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: KoinScreen()));
      await tester.pumpAndSettle();

      expect(find.text('2.000.000'), findsOneWidget);
      expect(find.text('Rp 200.000,00'), findsOneWidget);

      await tester.ensureVisible(find.text('KLAIM'));
      await tester.tap(find.text('KLAIM'));
      await tester.pumpAndSettle();

      expect(find.text('Klaim Berhasil!'), findsOneWidget);
      expect(WalletService.pointsNotifier.value, 1900000);
      expect(WalletService.saldoNotifier.value, 60000);
      expect(find.text('1.900.000'), findsOneWidget);
      expect(find.text('Rp 190.000,00'), findsOneWidget);
      expect(
        WalletService.transactionsNotifier.value.first['items'].first['status'],
        'Dana Masuk',
      );
    }, () => client);
  });
}
