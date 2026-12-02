import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class WalletService {
  static final WalletService _instance = WalletService._internal();
  factory WalletService() => _instance;
  WalletService._internal();

  // Saldo default Xema resmi Figma: Rp 76.565.000,00
  static final ValueNotifier<double> saldoNotifier = ValueNotifier<double>(76565000.0);

  static double get saldo => saldoNotifier.value;

  static String get formattedSaldo {
    final formatter = NumberFormat('#,###', 'id_ID');
    return '${formatter.format(saldoNotifier.value.toInt())},00';
  }

  static String formatRupiah(num value) {
    final formatter = NumberFormat('#,###', 'id_ID');
    return formatter.format(value.toInt());
  }

  static List<Map<String, dynamic>> get transactions => transactionsNotifier.value;

  static void reset() {
    saldoNotifier.value = 76565000.0;
    transactionsNotifier.value = [
      {
        'month': 'Oktober 2026',
        'items': [
          {
            'status': 'Dana Keluar',
            'title': 'Pembayaran e-Wallet\nBerhasil ke JENNY ROSA',
            'date': '5 Okt 2026, 21:00',
            'amount': '-Rp 50.000',
            'isIncome': false,
          },
          {
            'status': 'Dana Masuk',
            'title': 'Menerima saldo dari BSI\nZAVELLA MEICA',
            'date': '1 Okt 2026, 13:21',
            'amount': '+Rp 100.000',
            'isIncome': true,
          },
        ],
      },
      {
        'month': 'Agustus 2026',
        'items': [
          {
            'status': 'Dana Masuk',
            'title': 'Menerima saldo dari BRI\nAISHA PUTRI',
            'date': '23 Agu 2026, 18:06',
            'amount': '+Rp 100.000',
            'isIncome': true,
          },
        ],
      },
      {
        'month': 'Mei 2026',
        'items': [
          {
            'status': 'Dana Masuk',
            'title': 'Menerima saldo dari\nSEABANK QUEEN VICTORY',
            'date': '27 Mei 2026, 22:24',
            'amount': '+Rp 100.000',
            'isIncome': true,
          },
        ],
      },
    ];
  }
  static final ValueNotifier<List<Map<String, dynamic>>> transactionsNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([
    {
      'month': 'Oktober 2026',
      'items': [
        {
          'status': 'Dana Keluar',
          'title': 'Pembayaran e-Wallet\nBerhasil ke JENNY ROSA',
          'date': '5 Okt 2026, 21:00',
          'amount': '-Rp 50.000',
          'isIncome': false,
        },
        {
          'status': 'Dana Masuk',
          'title': 'Menerima saldo dari BSI\nZAVELLA MEICA',
          'date': '1 Okt 2026, 13:21',
          'amount': '+Rp 100.000',
          'isIncome': true,
        },
      ],
    },
    {
      'month': 'Agustus 2026',
      'items': [
        {
          'status': 'Dana Masuk',
          'title': 'Menerima saldo dari BRI\nAISHA PUTRI',
          'date': '23 Agu 2026, 18:06',
          'amount': '+Rp 100.000',
          'isIncome': true,
        },
      ],
    },
    {
      'month': 'Mei 2026',
      'items': [
        {
          'status': 'Dana Masuk',
          'title': 'Menerima saldo dari\nSEABANK QUEEN VICTORY',
          'date': '27 Mei 2026, 22:24',
          'amount': '+Rp 100.000',
          'isIncome': true,
        },
      ],
    },
  ]);

  static void withdrawCash({
    required String method,
    required double amount,
    required double adminFee,
    required String date,
  }) {
    final double totalDeduction = amount + adminFee;
    saldoNotifier.value = (saldoNotifier.value - totalDeduction).clamp(0, double.infinity);

    final newTx = {
      'status': 'Dana Keluar',
      'title': 'Tarik Tunai $method\nBerhasil',
      'date': date,
      'amount': '-Rp ${formatRupiah(totalDeduction)}',
      'isIncome': false,
    };

    final currentGroups = List<Map<String, dynamic>>.from(
      transactionsNotifier.value.map((g) => {
            'month': g['month'],
            'items': List<Map<String, dynamic>>.from(g['items']),
          }),
    );

    const String currentMonth = 'November 2026';
    if (currentGroups.isNotEmpty && currentGroups.first['month'] == currentMonth) {
      currentGroups.first['items'].insert(0, newTx);
    } else {
      currentGroups.insert(0, {
        'month': currentMonth,
        'items': [newTx],
      });
    }

    transactionsNotifier.value = currentGroups;
  }
}
