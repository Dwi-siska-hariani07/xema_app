import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'firebase_service.dart';

class WalletService {
  static final WalletService _instance = WalletService._internal();
  factory WalletService() => _instance;
  WalletService._internal();

  // Saldo default Xema resmi Figma: Rp 76.565.000,00
  static final ValueNotifier<double> saldoNotifier = ValueNotifier<double>(76565000.0);
  static final ValueNotifier<int> pointsNotifier = ValueNotifier<int>(2500);
  static final ValueNotifier<double> goldGramsNotifier = ValueNotifier<double>(5.2400);
  static final ValueNotifier<List<Map<String, dynamic>>> notificationsNotifier =
      ValueNotifier<List<Map<String, dynamic>>>(_defaultNotifications());

  // Profil aktif pengguna (default awal menjaga kompatibilitas test, langsung terganti saat login/daftar)
  static final ValueNotifier<String> userNameNotifier = ValueNotifier<String>('LISA ARUNIA');
  static final ValueNotifier<String> userEmailNotifier = ValueNotifier<String>('');
  static final ValueNotifier<String> userPhoneNotifier = ValueNotifier<String>('0851 2343 5656');
  static final ValueNotifier<String> userAddressNotifier = ValueNotifier<String>('');
  static String _userPin = '123456';

  static List<Map<String, dynamic>> _defaultNotifications() => [
        {
          'title': 'Waktunya Bayar Tagihan?',
          'body':
              'Daripada telat, langsung bayar tagihan Kartu Kredit kamu di Xema. Simpel dan gak pakai lama~',
          'date': '5 Okt 2026, 15:07',
          'type': 'promo',
          'is_read': true,
        },
        {
          'title': 'Simpel Ajaaa~',
          'body':
              'Setor & Tarik pakai Xema bisa langsung di Indomaret & Alfamart terdekatmu, gratis 7x biaya admin! S&K berlaku',
          'date': '30 Sep 2026, 12:04',
          'type': 'promo',
          'is_read': true,
        },
      ];

  static String get userName => userNameNotifier.value;
  static String get displayUserName =>
      userNameNotifier.value.trim().isEmpty ? 'PENGGUNA XEMA' : userNameNotifier.value.toUpperCase();
  static String get userEmail => userEmailNotifier.value;
  static String get userPhone => userPhoneNotifier.value;
  static String get userAddress => userAddressNotifier.value;
  static String get userPin => _userPin;

  static String get formattedUserPhone {
    final digits = userPhoneNotifier.value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 10) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 8)} ${digits.substring(8)}';
    }
    return userPhoneNotifier.value.isEmpty ? '0851 2343 5656' : userPhoneNotifier.value;
  }

  static String get maskedUserPhone {
    final digits = userPhoneNotifier.value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 7) {
      final prefix = digits.substring(0, 3);
      final suffix = digits.substring(digits.length - 3);
      return '$prefix${'*' * (digits.length - 6)}$suffix';
    }
    return '085******656';
  }

  static void setUserProfile({
    String? name,
    String? email,
    String? phone,
    String? address,
  }) {
    if (name != null && name.trim().isNotEmpty) {
      userNameNotifier.value = name.trim();
    } else if (email != null &&
        email.contains('@') &&
        (userNameNotifier.value == 'LISA ARUNIA' || userNameNotifier.value.trim().isEmpty)) {
      userNameNotifier.value = email.split('@').first;
    }
    if (email != null && email.trim().isNotEmpty) {
      userEmailNotifier.value = email.trim();
    }
    if (phone != null && phone.trim().isNotEmpty) {
      userPhoneNotifier.value = phone.trim();
    }
    if (address != null && address.trim().isNotEmpty) {
      userAddressNotifier.value = address.trim();
    }
  }

  static void setUserPin(String pin) {
    if (pin.length == 6) {
      _userPin = pin;
    }
  }

  static bool verifyPin(String enteredPin) {
    return enteredPin.length == 6 && enteredPin == _userPin;
  }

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
    pointsNotifier.value = 2500;
    goldGramsNotifier.value = 5.2400;
    notificationsNotifier.value = _defaultNotifications();
    userNameNotifier.value = 'LISA ARUNIA';
    userEmailNotifier.value = '';
    userPhoneNotifier.value = '0851 2343 5656';
    userAddressNotifier.value = '';
    _userPin = '123456';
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

    unawaited(
      ApiService.submitTransaction(
        type: 'tarik_tunai',
        title: 'Tarik Tunai $method',
        provider: method,
        paymentMethod: 'Saldo Xema Wallet',
        amount: amount.toInt(),
        adminFee: adminFee.toInt(),
      ),
    );
  }

  /// Mencatat riwayat transaksi lokal ke notifier (dipakai bersama untuk Wallet & Bank).
  static void recordLocalTransactionOnly({
    required String title,
    required int totalAmount,
    bool deductWallet = false,
    bool isIncome = false,
  }) {
    if (isIncome) {
      saldoNotifier.value += totalAmount;
    } else if (deductWallet) {
      saldoNotifier.value =
          (saldoNotifier.value - totalAmount).clamp(0, double.infinity);
    }

    final newTx = {
      'status': isIncome ? 'Dana Masuk' : 'Dana Keluar',
      'title': title,
      'date': 'Baru saja',
      'amount': '${isIncome ? '+' : '-'}Rp ${formatRupiah(totalAmount)}',
      'isIncome': isIncome,
    };

    final currentGroups = List<Map<String, dynamic>>.from(
      transactionsNotifier.value.map((g) => {
            'month': g['month'],
            'items': List<Map<String, dynamic>>.from(g['items']),
          }),
    );

    const String currentMonth = 'Desember 2026';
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

  /// Mencatat transaksi umum (Pulsa/Kuota/Transfer/Game/Emas/dll) secara lokal sekaligus sinkron ke REST API Laravel.
  static void recordLocalAndSyncTransaction({
    required String type,
    required String title,
    required String targetNumber,
    required String paymentMethod,
    required int totalAmount,
    int adminFee = 0,
    String? provider,
    bool isIncome = false,
  }) {
    final lowerMethod = paymentMethod.toLowerCase();
    final isWallet = lowerMethod.contains('saldo xema') || lowerMethod == 'xema';
    recordLocalTransactionOnly(
      title: targetNumber.isEmpty ? title : '$title\n$targetNumber',
      totalAmount: totalAmount,
      deductWallet: isWallet && !isIncome,
      isIncome: isIncome,
    );

    final baseAmount = (totalAmount - adminFee).clamp(1000, totalAmount);
    unawaited(
      ApiService.submitTransaction(
        type: type,
        title: title,
        targetNumber: targetNumber.isEmpty ? null : targetNumber,
        provider: provider,
        paymentMethod: paymentMethod,
        amount: baseAmount,
        adminFee: adminFee,
      ),
    );
  }

  /// Menukar Xema Poin menjadi saldo wallet secara lokal dan sinkron ke API.
  static bool redeemPoints({
    required int pointsCost,
    required int cashReward,
  }) {
    if (pointsNotifier.value < pointsCost) {
      return false;
    }
    pointsNotifier.value -= pointsCost;
    recordLocalAndSyncTransaction(
      type: 'topup',
      title: 'Tukar ${formatRupiah(pointsCost)} Xema Poin',
      targetNumber: 'Xema Reward',
      paymentMethod: 'Xema Poin',
      totalAmount: cashReward,
      adminFee: 0,
      isIncome: true,
    );
    return true;
  }

  /// Membersihkan seluruh sesi pengguna lokal & Firebase saat Log Out.
  static Future<void> signOutSession() async {
    ApiService.authToken = null;
    reset();
    await FirebaseService.signOut();
  }
}
