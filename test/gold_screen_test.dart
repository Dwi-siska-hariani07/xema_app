import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/gold_service.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/gold_screen.dart';

void main() {
  for (final buy in [true, false]) {
    final side = buy ? 'buy' : 'sell';
    testWidgets('GoldScreen sends $side to Laravel and renders its receipt', (
      tester,
    ) async {
      WalletService.reset();
      WalletService.setUserProfile(name: 'AKUN UJI', phone: '080000000000');
      ApiService.authToken = 'widget-test-token';
      addTearDown(() {
        ApiService.authToken = null;
        WalletService.reset();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;

      const amount = 100000;
      final balance = buy ? 1400000 : 1600000;
      final goldGrams = buy ? 5.2834 : 0.0423;
      final saleQuote = {
        'units': 445,
        'price': 2250000,
        'amount': amount,
        'admin_fee': 0,
        'tax': 0,
        'total_amount': amount,
      };
      final date = DateTime.now()
          .toUtc()
          .add(const Duration(hours: 7))
          .toIso8601String()
          .substring(0, 10);
      final summary = {
        'prices': {'buy': 2300000, 'sell': 2250000},
        'cost': null,
        'buy_left': 2500000,
        'sell_left': 1000000,
        'minimum_sell_amount': 100000,
        'day': date,
      };
      final trades = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer widget-test-token');
        switch (request.url.path) {
          case '/api/gold/summary':
            expect(request.method, 'GET');
            return http.Response(
              jsonEncode({
                ...summary,
                'balance': trades.isEmpty ? 1500000 : balance,
                'gold_grams': trades.isEmpty ? (buy ? 5.24 : 0.0868) : goldGrams
              }),
              200,
            );
          case '/api/gold/sell/quote':
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {'amount': 100000});
            return http.Response(jsonEncode({'quote': saleQuote}), 200);
          case final path when path == '/api/gold/$side':
            expect(request.method, 'POST');
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            trades.add(payload);
            return http.Response(
              jsonEncode({
                ...summary,
                'balance': balance,
                'gold_grams': goldGrams,
                'trade': {
                  ...saleQuote,
                  'reference_no': 'GOLD-TEST-001',
                  'units': buy ? 434 : 445,
                  'status': 'success',
                  'executed_at': '2026-12-16T12:00:00Z',
                },
              }),
              201,
            );
          case '/api/transactions':
          case '/api/notifications':
            return http.Response('{"status":"success","data":[]}', 200);
          default:
            fail(
                'Unexpected API request ${request.method} ${request.url.path}');
        }
      });
      addTearDown(client.close);

      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: GoldScreen(),
        ));
        await tester.pumpAndSettle();
        expect(find.text(buy ? '5,2400 Gram' : '0,0868 Gram'), findsOneWidget);
        expect(find.text('Modal belum tersedia'), findsOneWidget);

        await tester.tap(find.text(buy ? 'BELI' : 'JUAL'));
        await tester.pumpAndSettle();
        if (buy) {
          final quickChoice = find.text('Rp 100.000').first;
          await tester.ensureVisible(quickChoice);
          await tester.tap(quickChoice);
        } else {
          final next = find.widgetWithText(ElevatedButton, 'Lanjutkan');
          expect(tester.widget<ElevatedButton>(next).onPressed, isNull);
          final input = find.byKey(const ValueKey('goldSaleNominal'));
          await tester.enterText(input, '99999');
          await tester.pumpAndSettle();
          expect(tester.widget<ElevatedButton>(next).onPressed, isNull);
          expect(find.text('Minimal jual Rp 100.000.'), findsOneWidget);
          await tester.tap(find.text('Rp 100.000'));
          await tester.pumpAndSettle();
          expect(tester.widget<ElevatedButton>(next).onPressed, isNotNull);
          expect(find.textContaining('0,0445 Gram', findRichText: true),
              findsOneWidget);
          await tester.enterText(input, '999999999');
          await tester.pumpAndSettle();
          expect(tester.widget<ElevatedButton>(next).onPressed, isNull);
          expect(
              find.text('Limit harian 100 gram terlampaui.'), findsOneWidget);
          await tester.enterText(input, '20000000');
          await tester.pumpAndSettle();
          expect(find.text('Saldo emas tidak cukup.'), findsOneWidget);
          await tester.tap(find.text('Rp 300.000'));
          await tester.pumpAndSettle();
          expect(tester.widget<ElevatedButton>(next).onPressed, isNull);
          await tester.tap(find.text('Rp 100.000'));
          await tester.pumpAndSettle();
          expect(find.text('100.000'), findsOneWidget);
          await tester.tap(input);
          await tester.pumpAndSettle();
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          await tester.pumpAndSettle();
          expect(tester.getBottomRight(next).dy, lessThanOrEqualTo(552));
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
          await tester.drag(
              find.byType(SingleChildScrollView).first, const Offset(0, 400));
          await tester.pumpAndSettle();
        }
        await tester.pumpAndSettle();

        final next = find.text(buy ? 'Konfirmasi' : 'Lanjutkan');
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('Detail Transaksi'), findsOneWidget);

        final confirm = find.text('Konfirmasi');
        await tester.ensureVisible(confirm);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi PIN'), findsOneWidget);

        for (final digit in '012345'.split('')) {
          await tester.tap(find.text(digit).first);
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(trades, hasLength(1));
        if (buy) {
          expect(trades.single, containsPair('amount', amount));
        } else {
          expect(trades.single, containsPair('amount', 100000));
          expect(trades.single, containsPair('expected_total', amount));
          expect(find.text('16 Des 2026 19:00:00 WIB'), findsOneWidget);
        }
        expect(trades.single,
            containsPair('expected_price', buy ? 2300000 : 2250000));
        expect(trades.single, containsPair('pin', '012345'));
        expect(trades.single['request_id'], matches(RegExp(r'^[0-9a-f]{32}$')));
        expect(find.text('Bukti Transaksi'), findsOneWidget);
        expect(find.text('GOLD-TEST-001'), findsOneWidget);

        final done = find.text('OK');
        await tester.ensureVisible(done);
        await tester.tap(done);
        await tester.pumpAndSettle();
        expect(find.text(buy ? '5,2834 Gram' : '0,0423 Gram'), findsOneWidget);
        expect(WalletService.saldo, balance);
      }, () => client);
    });
  }

  testWidgets('sale asks for confirmation again when server price changes',
      (tester) async {
    WalletService.reset();
    ApiService.authToken = 'widget-test-token';
    addTearDown(() {
      ApiService.authToken = null;
      WalletService.reset();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    var price = 2250000;
    final submitted = <Map<String, dynamic>>[];
    final day = DateTime.now()
        .toUtc()
        .add(const Duration(hours: 7))
        .toIso8601String()
        .substring(0, 10);
    Map<String, dynamic> summary() => {
          'prices': {'buy': 2400000, 'sell': price},
          'cost': null,
          'buy_left': 2500000,
          'sell_left': 1000000,
          'minimum_sell_amount': 100000,
          'day': day,
          'balance': 1000000,
          'gold_grams': 1.0,
        };
    final client = MockClient((request) async {
      switch (request.url.path) {
        case '/api/gold/summary':
          return http.Response(jsonEncode(summary()), 200);
        case '/api/gold/sell/quote':
          final amount = jsonDecode(request.body)['amount'] as int;
          final units = (amount * 10000 + price - 1) ~/ price;
          return http.Response(
              jsonEncode({
                ...summary(),
                'quote': {
                  'units': units,
                  'price': price,
                  'amount': amount,
                  'admin_fee': 0,
                  'tax': 0,
                  'total_amount': amount,
                },
              }),
              200);
        case '/api/gold/sell':
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          submitted.add(body);
          if (submitted.length == 1) {
            return http.Response(jsonEncode({'message': 'PIN salah.'}), 422);
          }
          if (submitted.length == 2) {
            price = 2300000;
            return http.Response(
                jsonEncode(
                    {'message': 'Harga berubah. Buka kembali halaman emas.'}),
                409);
          }
          final amount = body['amount'] as int;
          final units = (amount * 10000 + price - 1) ~/ price;
          return http.Response(
              jsonEncode({
                ...summary(),
                'balance': 1000000 + amount,
                'gold_grams': 1 - units / 10000,
                'trade': {
                  'units': units,
                  'price': price,
                  'amount': amount,
                  'admin_fee': 0,
                  'tax': 0,
                  'total_amount': amount,
                  'status': 'success',
                  'reference_no': 'GOLD-REPRICE',
                  'executed_at': '2026-12-16T12:00:00Z',
                },
              }),
              201);
        case '/api/transactions':
        case '/api/notifications':
          return http.Response('{"status":"success","data":[]}', 200);
        default:
          fail('Unexpected request: ${request.url}');
      }
    });
    addTearDown(client.close);

    Future<void> enterPin(String pin) async {
      for (final digit in pin.split('')) {
        await tester.tap(find.text(digit).first);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    }

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: GoldScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('JUAL'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rp 300.000'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konfirmasi'));
      await tester.pumpAndSettle();
      await enterPin('111111');
      expect(submitted, hasLength(1));
      expect(find.text('PIN salah.'), findsOneWidget);
      expect(WalletService.saldo, 1000000);
      await enterPin('012345');
      expect(submitted, hasLength(2));
      expect(submitted[0]['request_id'], submitted[1]['request_id']);
      expect(
          find.text(
              'Harga berubah. Periksa rincian terbaru dan konfirmasi kembali.'),
          findsOneWidget);
      expect(find.text('Konfirmasi PIN'), findsNothing);
      expect(WalletService.saldo, 1000000);
      await tester.tap(find.text('Konfirmasi'));
      await tester.pumpAndSettle();
      await enterPin('012345');
      expect(submitted, hasLength(3));
      expect(submitted.last['request_id'], isNot(submitted[1]['request_id']));
      expect(submitted.last['expected_price'], 2300000);
      expect(submitted.last['amount'], 300000);
      expect(submitted.last['expected_total'], 300000);
      expect(find.text('GOLD-REPRICE'), findsOneWidget);
      expect(WalletService.saldo, 1300000);
    }, () => client);
  });

  test('old server preserves its original unit-based conversion and minimum',
      () {
    final order = GoldOrder(
        buy: false,
        summary: GoldSummary.fromJson({
          'prices': {'buy': 2300000, 'sell': 2250000},
          'cost': null,
          'buy_left': 2500000,
          'sell_left': 1000000,
          'day': '2026-12-18',
        }));
    expect(order.minimumSaleRupiah, 112500);
    expect(order.saleUnits(100000), 444);
    expect(order.saleUnits(300000), 1333);
    expect(order.estimateSale(1333), 299925);
    expect(order.saleUnits(112500), 500);
  });

  test('amount-based sale has exact Rp100000 minimum and rounds debit up', () {
    final order = GoldOrder(
        buy: false,
        summary: GoldSummary.fromJson({
          'prices': {'buy': 2300000, 'sell': 2250000},
          'cost': null,
          'buy_left': 2500000,
          'sell_left': 1000000,
          'day': '2026-12-18',
          'minimum_sell_amount': 100000,
        }));
    expect(order.minimumSaleRupiah, 100000);
    expect(order.saleUnits(100000), 445);
    expect(order.saleUnits(300000), 1334);
  });
}
