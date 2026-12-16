import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/transfer_screen.dart';

void main() {
  testWidgets('transfer receipt fits its reference, fee, total and OK button',
      (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ApiService.authToken = 'transfer-layout-test';
    addTearDown(() => ApiService.authToken = null);
    WalletService.reset();
    WalletService.setUserProfile(
      name: 'Nama Pengguna Xema',
      phone: '085178026366',
    );
    addTearDown(WalletService.reset);

    final client = MockClient((request) async {
      final path = request.url.path;
      final data = switch (path) {
        '/api/transfer-rules' => {
            'minimum_amount': 10000,
            'admin_fee': 2000,
            'banks': {
              'BSI': [8, 16]
            },
          },
        '/api/auth/pin/verify' => {'status': 'success'},
        '/api/transactions' when request.method == 'POST' => {
            'transaction': {
              'reference_no': 'XM-TR-b1999c6c559509ff3e68184207c98c32',
              'created_at': '2026-12-13T16:29:00.000000Z',
              'amount': 90000,
              'admin_fee': 2000,
              'total_amount': 92000,
            },
            'wallet': {
              'balance': 1408000,
              'xema_points': 2500,
              'gold_grams': 0
            },
          },
        '/api/transactions' || '/api/notifications' => {'data': []},
        _ => throw StateError('Unexpected request: $path'),
      };
      return http.Response(jsonEncode(data), 200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: TransferScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 1');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 2');
      for (var i = 0; i < 9; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 3');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 4');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 5');
      await tester.tap(find.text('Konfirmasi'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 6');
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      }
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'stage 7');

      final total = find.text('Rp 92.000', findRichText: true);
      final ok = find.text('OK');
      expect(find.text('Bukti Transfer Demo'), findsOneWidget);
      expect(total, findsOneWidget);
      expect(ok, findsOneWidget);
      expect(
          tester.getBottomLeft(total).dy, lessThan(tester.getTopLeft(ok).dy));
      expect(ok.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => client);
  });
}
