import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/core/api_service.dart';
import 'package:xema_app/core/wallet_service.dart';

void main() {
  // Only run against the disposable Laravel fixture with a fake Firebase provider.
  const fixture = bool.fromEnvironment('XEMA_TEST_LARAVEL');
  test('Firebase exchange, Sanctum session and gold wallet', () async {
    expect(Uri.parse(ApiService.baseUrl).host, '127.0.0.1');
    addTearDown(() {
      ApiService.authToken = null;
      WalletService.reset();
    });
    Future<String> login([String? pin]) => ApiService.exchangeFirebaseToken(
      idToken: 'fixture-identity',
      authProvider: 'email',
      pin: pin,
    );
    expect(await login(), 'pin_setup');
    expect(await login('012345'), 'success');
    expect(ApiService.authToken, isNotEmpty);
    expect(WalletService.saldo, 1500000);
    expect(WalletService.goldGramsNotifier.value, 0);
    final summary = await ApiService.gold('summary');
    expect(summary['gold_grams'], 0);
    final buy = {
      'amount': 230000,
      'pin': '012345',
      'request_id': 'fixture-buy',
    };
    await ApiService.gold('buy', body: buy);
    await ApiService.gold('buy', body: buy);
    expect(WalletService.saldo, 1270000);
    expect(WalletService.goldGramsNotifier.value, 0.1);
    await ApiService.gold('sell', body: {
      'amount': 225000,
      'pin': '012345',
      'request_id': 'fixture-sell',
    });
    expect(await login(), 'success');
    expect(WalletService.goldGramsNotifier.value, 0);
    expect(WalletService.saldo, 1495000);
    expect(WalletService.transactions.single['items'], hasLength(2));
    expect(await ApiService.verifyTransactionPin('012345'), isTrue);
    final payment = await ApiService.submitTransaction(
      type: 'game',
      title: 'Roblox 80 Robux',
      targetNumber: 'XemaPlayer_07',
      provider: 'Roblox',
      paymentMethod: 'Saldo Xema Wallet',
      amount: 16000,
    );
    expect(payment?['transaction']['status'], 'success');
    expect(WalletService.saldo, 1479000);
    expect(WalletService.transactions.single['items'], hasLength(3));
  }, skip: !fixture);
}
