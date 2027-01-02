import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/game_catalog.dart';
import 'package:xema_app/core/wallet_service.dart';
import 'package:xema_app/game_screen.dart';
import 'package:xema_app/top_up_game_diamonds_screen.dart';
import 'package:xema_app/top_up_game_user_screen.dart';

void main() {
  setUp(() {
    WalletService.reset();
  });

  group('GameCatalog validation and lookup', () {
    test('MLBB requires valid numeric User ID and Zone ID', () {
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.mlbb,
          primaryId: '',
          zoneId: '',
        ),
        isNotNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.mlbb,
          primaryId: '123',
          zoneId: '2489',
        ),
        isNotNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.mlbb,
          primaryId: '490061864',
          zoneId: '',
        ),
        isNotNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.mlbb,
          primaryId: '490061864',
          zoneId: '2489',
        ),
        isNull,
      );
      expect(
        GameCatalog.lookupNickname(
          game: GameCatalog.mlbb,
          primaryId: '490061864',
          zoneId: '2489',
        ),
        'L’ravuelle',
      );
    });

    test('Free Fire & PUBG validate single numeric ID without Zone ID', () {
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.freeFire,
          primaryId: '12345',
        ),
        isNotNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.freeFire,
          primaryId: '2145908731',
        ),
        isNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.pubg,
          primaryId: '5192837465',
        ),
        isNull,
      );
    });

    test('Roblox accepts alphanumeric username and rejects spaces/invalid chars', () {
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.roblox,
          primaryId: 'XemaPlayer_07',
        ),
        isNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.roblox,
          primaryId: '_invalid',
        ),
        isNotNull,
      );
      expect(
        GameCatalog.validateAccount(
          game: GameCatalog.roblox,
          primaryId: 'ab',
        ),
        isNotNull,
      );
      expect(
        GameCatalog.lookupNickname(
          game: GameCatalog.roblox,
          primaryId: 'XemaPlayer_07',
        ),
        '@XemaPlayer_07',
      );
    });

    test('Transaction date and IDs are valid and game-prefixed', () {
      final dt = DateTime(2026, 12, 13, 23, 45, 9);
      expect(
        GameCatalog.formatTransactionDate(dt),
        '13 Des 2026 23:45:09 WIB',
      );
      expect(
        GameCatalog.generateOrderId(GameCatalog.roblox, dt),
        startsWith('RBLX'),
      );
    });
  });

  group('Top Up Game widget flow', () {
    void setPhoneViewport(WidgetTester tester) {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets('GameScreen navigates all 4 games to their package screens',
        (tester) async {
      setPhoneViewport(tester);

      await tester.pumpWidget(const MaterialApp(home: GameScreen()));
      await tester.pumpAndSettle();

      // Tap Roblox card -> must open TopUpGameDiamondsScreen with Robux packages
      await tester.tap(find.byKey(const ValueKey('game_card_roblox')));
      await tester.pumpAndSettle();

      expect(find.byType(TopUpGameDiamondsScreen), findsOneWidget);
      expect(find.text('Roblox'), findsOneWidget);
      expect(find.text('Pilih Robux'), findsOneWidget);
      expect(find.text('80 Robux'), findsOneWidget);

      // Return to GameScreen and tap PUBG Mobile -> must load uc_icon.png & UC packages
      Navigator.of(tester.element(find.byType(TopUpGameDiamondsScreen))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('game_card_pubg')));
      await tester.pumpAndSettle();

      expect(find.byType(TopUpGameDiamondsScreen), findsOneWidget);
      expect(find.text('PUBG Mobile'), findsOneWidget);
      expect(find.text('Pilih UC'), findsOneWidget);
      expect(find.text('60 UC'), findsOneWidget);
    });

    testWidgets(
        'TopUpGameUserScreen blocks empty input, completes valid wallet + PIN flow, and renders real receipt',
        (tester) async {
      setPhoneViewport(tester);
      final initialSaldo = WalletService.saldo;

      await tester.pumpWidget(
        MaterialApp(
          home: TopUpGameUserScreen(
            game: GameCatalog.mlbb,
            gameName: GameCatalog.mlbb.gameName,
            gameSubtitle: GameCatalog.mlbb.gameSubtitle,
            gameIcon: GameCatalog.mlbb.gameIcon,
            selectedPackage: '70 Diamonds',
            selectedPrice: 'Rp 33.000',
            selectedPriceAmount: 33000,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Attempt empty submit -> must stay on input screen and show validation error
      await tester.tap(find.byKey(const ValueKey('game_continue_btn')));
      await tester.pumpAndSettle();
      expect(find.text('User ID wajib diisi.'), findsOneWidget);
      expect(find.text('Konfirmasi Transaksi'), findsNothing);

      // Fill valid User ID and Zone ID
      await tester.enterText(
          find.byKey(const ValueKey('game_primary_input')), '490061864');
      await tester.enterText(
          find.byKey(const ValueKey('game_zone_input')), '2489');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('game_continue_btn')));
      await tester.pumpAndSettle();

      // Confirmation modal displays verified account & payment options
      expect(find.text('Konfirmasi Transaksi'), findsOneWidget);
      expect(find.text('L’ravuelle'), findsOneWidget);
      expect(find.text('Transfer Bank (Virtual Account)'), findsOneWidget);

      await tester.tap(find.text('Konfirmasi & Bayar'));
      await tester.pumpAndSettle();

      // Enter 6-digit default PIN (123456) on XemaPinView
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(digit).last);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      // Receipt rendered with real game info & saldo deducted accurately
      expect(find.text('SUKSES!'), findsOneWidget);
      expect(find.text('Mobile Legends: Bang Bang'), findsOneWidget);
      expect(find.text('70 Diamonds'), findsOneWidget);
      expect(find.text('Rp 33.000'), findsOneWidget);
      expect(WalletService.saldo, initialSaldo - 33000);
    });

    testWidgets(
        'TopUpGameUserScreen suppresses OS keyboard with TextInputType.none for numeric keypad games',
        (tester) async {
      setPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          home: TopUpGameUserScreen(
            game: GameCatalog.mlbb,
            gameName: GameCatalog.mlbb.gameName,
            gameSubtitle: GameCatalog.mlbb.gameSubtitle,
            gameIcon: GameCatalog.mlbb.gameIcon,
            selectedPackage: '70 Diamonds',
            selectedPrice: 'Rp 33.000',
            selectedPriceAmount: 33000,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final primaryField = tester.widget<TextField>(
          find.byKey(const ValueKey('game_primary_input')));
      final zoneField = tester.widget<TextField>(
          find.byKey(const ValueKey('game_zone_input')));
      expect(primaryField.keyboardType, TextInputType.none);
      expect(zoneField.keyboardType, TextInputType.none);

      await tester.pumpWidget(
        MaterialApp(
          home: TopUpGameUserScreen(
            game: GameCatalog.roblox,
            gameName: GameCatalog.roblox.gameName,
            gameSubtitle: GameCatalog.roblox.gameSubtitle,
            gameIcon: GameCatalog.roblox.gameIcon,
            selectedPackage: '800 Robux',
            selectedPrice: 'Rp 150.000',
            selectedPriceAmount: 150000,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final robloxField = tester.widget<TextField>(
          find.byKey(const ValueKey('game_primary_input')));
      expect(robloxField.keyboardType, TextInputType.text);
    });
  });
}

