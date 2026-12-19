import 'dart:async';
import 'dart:math';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'wallet_service.dart';

class GoldSummary {
  final int buyPrice;
  final int sellPrice;
  final int? cost;
  final int buyLeft;
  final int sellLeft;
  final int? minimumSellAmount;
  final String day;

  GoldSummary.fromJson(Map<String, dynamic> data)
      : buyPrice = data['prices']['buy'] as int,
        sellPrice = data['prices']['sell'] as int,
        cost = data['cost'] as int?,
        buyLeft = data['buy_left'] as int,
        sellLeft = data['sell_left'] as int,
        minimumSellAmount = data['minimum_sell_amount'] as int?,
        day = data['day'] as String;

  static Future<GoldSummary> load() async {
    await initializeDateFormatting('id_ID');
    return GoldSummary.fromJson(await ApiService.gold('summary'));
  }

  int remaining(bool buy) {
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    if (day != DateFormat('yyyy-MM-dd', 'en').format(now)) {
      return buy ? 2500000 : 1000000;
    }
    return buy ? buyLeft : sellLeft;
  }
}

class GoldSaleQuote {
  static const unitsPerGram = 10000;

  final int units;
  final int price;
  final int amount;
  final int adminFee;
  final int tax;
  final int net;

  double get grams => units / unitsPerGram;

  GoldSaleQuote.fromJson(Map<String, dynamic> quote)
      : units = quote['units'] as int,
        price = quote['price'] as int,
        amount = quote['amount'] as int,
        adminFee = quote['admin_fee'] as int,
        tax = quote['tax'] as int,
        net = quote['total_amount'] as int;
}

class GoldReceipt {
  final double grams;
  final int? price;
  final int amount;
  final int adminFee;
  final int net;
  final int tax;
  final String status;
  final String reference;
  final DateTime time;

  GoldReceipt(Map<String, dynamic> trade, {required bool buy})
      : grams = (trade['units'] as int) / 10000,
        price = trade['price'] as int?,
        amount = trade['amount'] as int,
        adminFee = buy ? 0 : trade['admin_fee'] as int,
        tax = trade['tax'] as int,
        net = buy ? trade['amount'] as int : trade['total_amount'] as int,
        status = buy ? 'success' : trade['status'] as String,
        reference = trade['reference_no'] as String,
        time = DateTime.parse(trade['executed_at'] as String)
            .toUtc()
            .add(const Duration(hours: 7));
}

class GoldOrder {
  GoldOrder({required this.buy, required this.summary});

  GoldSummary summary;
  final bool buy;
  int get price => buy ? summary.buyPrice : summary.sellPrice;
  (int, int?, int?)? _pendingOrder;
  String? _requestId;
  GoldReceipt? receipt;
  GoldSummary? updated;

  double grams(int amount) =>
      ((amount * 10000 + (buy ? 0 : price - 1)) ~/ price) / 10000;

  int tax(int amount) => !buy && amount > 10000000 ? (amount + 200) ~/ 400 : 0;

  String? validate(int amount) {
    if (buy && amount < 50000 && amount * 10 < price) {
      return 'Minimal beli Rp50.000 atau 0,1 gram.';
    }
    if (!buy && amount < minimumSaleRupiah) {
      return 'Nominal penjualan di bawah minimum.';
    }
    if (amount * 10000 > summary.remaining(buy) * price) {
      return 'Limit harian ${buy ? 250 : 100} gram terlampaui.';
    }
    if (buy && amount > WalletService.saldo) return 'Saldo Xema tidak cukup.';
    if (!buy && grams(amount) > WalletService.goldGramsNotifier.value) {
      return 'Saldo emas tidak cukup.';
    }
    return null;
  }

  // Amount-based quotes preserve the exact requested Rupiah amount, and
  // round the metal debit up to the supported unit. Older servers still
  // use unit-based quotes and their original minimum.
  bool get supportsRupiahSale => summary.minimumSellAmount != null;

  int saleUnits(int rupiah) =>
      (rupiah * GoldSaleQuote.unitsPerGram +
          (supportsRupiahSale ? price - 1 : 0)) ~/
      price;

  int get minimumSaleRupiah =>
      summary.minimumSellAmount ??
      (500 * price + GoldSaleQuote.unitsPerGram - 1) ~/
          GoldSaleQuote.unitsPerGram;

  Future<void> refreshSummary() async {
    summary = await GoldSummary.load();
  }

  int estimateSale(int units) => units * price ~/ GoldSaleQuote.unitsPerGram;

  String? validateSale(int units) {
    if (units < saleUnits(minimumSaleRupiah)) {
      return 'Nominal penjualan di bawah minimum.';
    }
    if (units > summary.remaining(false)) {
      return 'Limit harian 100 gram terlampaui.';
    }
    final held =
        (WalletService.goldGramsNotifier.value * GoldSaleQuote.unitsPerGram)
            .round();
    if (units > held) return 'Saldo emas tidak cukup.';
    return null;
  }

  Future<GoldSaleQuote> quoteSale(int rupiah) async {
    final response = await ApiService.gold('sell/quote',
        body: supportsRupiahSale
            ? {'amount': rupiah}
            : {'units': saleUnits(rupiah)});
    return GoldSaleQuote.fromJson(response['quote'] as Map<String, dynamic>);
  }

  Future<void> submit(int amount, String pin) =>
      _submit(amount, pin, {'amount': amount, 'expected_price': price});

  Future<void> submitSale(GoldSaleQuote quote, String pin) =>
      _submit(supportsRupiahSale ? quote.amount : quote.units, pin, {
        if (supportsRupiahSale)
          'amount': quote.amount
        else
          'units': quote.units,
        'expected_price': quote.price,
        'expected_total': quote.net,
      });

  Future<void> _submit(
      int quantity, String pin, Map<String, int> details) async {
    final pending =
        (quantity, details['expected_price'], details['expected_total']);
    if (_pendingOrder != pending) {
      _pendingOrder = pending;
      final random = Random.secure();
      _requestId = List.generate(
              16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
          .join();
    }
    final response = await ApiService.gold(buy ? 'buy' : 'sell', body: {
      'request_id': _requestId,
      ...details,
      'pin': pin,
    });
    updated = GoldSummary.fromJson(response);
    receipt = GoldReceipt(response['trade'] as Map<String, dynamic>, buy: buy);
    unawaited(ApiService.fetchTransactions());
    if (!buy) unawaited(ApiService.fetchNotifications());
  }
}
