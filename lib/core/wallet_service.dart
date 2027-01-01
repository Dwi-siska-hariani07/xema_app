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
  static final ValueNotifier<double> goldGramsNotifier = ValueNotifier<double>(0);
  static final ValueNotifier<List<Map<String, dynamic>>> notificationsNotifier =
      ValueNotifier<List<Map<String, dynamic>>>(_defaultNotifications());

  // Profil aktif pengguna (default awal menjaga kompatibilitas test, langsung terganti saat login/daftar)
  static final ValueNotifier<String> userNameNotifier = ValueNotifier<String>('LISA ARUNIA');
  static final ValueNotifier<String> userEmailNotifier = ValueNotifier<String>('');
  static final ValueNotifier<String> userPhoneNotifier = ValueNotifier<String>('0851 2343 5656');
  static final ValueNotifier<String> userAddressNotifier = ValueNotifier<String>('');
  static final ValueNotifier<Uint8List?> userAvatarBytesNotifier =
      ValueNotifier<Uint8List?>(null);
  static final ValueNotifier<String> userKtpNumberNotifier =
      ValueNotifier<String>('');
  static final ValueNotifier<String?> userKtpFileNameNotifier =
      ValueNotifier<String?>(null);
  static final ValueNotifier<Uint8List?> userKtpPhotoBytesNotifier =
      ValueNotifier<Uint8List?>(null);
  static String _userPin = '123456';
  static const int maxPinAttempts = 3;
  static const int freeAdminQuotaLimit = 10;
  static final ValueNotifier<int> failedPinAttemptsNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<bool> isPinBlockedNotifier = ValueNotifier<bool>(false);
  static final ValueNotifier<int> usedFreeAdminCountNotifier = ValueNotifier<int>(0);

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
    return userPhoneNotifier.value.isEmpty ? 'Belum diisi' : userPhoneNotifier.value;
  }

  static String get maskedUserPhone {
    final digits = userPhoneNotifier.value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 7) {
      final prefix = digits.substring(0, 3);
      final suffix = digits.substring(digits.length - 3);
      return '$prefix${'*' * (digits.length - 6)}$suffix';
    }
    return userPhoneNotifier.value.isEmpty ? '-' : userPhoneNotifier.value;
  }

  static void setUserProfile({
    String? name,
    String? email,
    String? phone,
    String? address,
    bool clearEmptyPhone = false,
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
    } else if (clearEmptyPhone) {
      userPhoneNotifier.value = '';
    }
    if (address != null && address.trim().isNotEmpty) {
      userAddressNotifier.value = address.trim();
    }
  }

  static void setUserMedia({
    String? ktpNumber,
    bool clearKtpNumber = false,
    String? ktpFileName,
    Uint8List? avatarBytes,
    bool clearAvatar = false,
    Uint8List? ktpPhotoBytes,
    bool clearKtpPhoto = false,
  }) {
    if (clearKtpNumber) {
      userKtpNumberNotifier.value = '';
    } else if (ktpNumber != null) {
      userKtpNumberNotifier.value = ktpNumber.trim();
    }

    if (clearAvatar) {
      userAvatarBytesNotifier.value = null;
    } else if (avatarBytes != null) {
      userAvatarBytesNotifier.value = avatarBytes;
    }

    if (clearKtpPhoto) {
      userKtpPhotoBytesNotifier.value = null;
      userKtpFileNameNotifier.value = null;
    } else {
      if (ktpPhotoBytes != null) {
        userKtpPhotoBytesNotifier.value = ktpPhotoBytes;
      }
      if (ktpFileName != null && ktpFileName.trim().isNotEmpty) {
        userKtpFileNameNotifier.value = ktpFileName.trim();
      }
    }
  }

  static void setUserPin(String pin) {
    if (pin.length == 6) {
      _userPin = pin;
      unblockPin();
    }
  }

  static void unblockPin() {
    failedPinAttemptsNotifier.value = 0;
    isPinBlockedNotifier.value = false;
  }

  static bool verifyPin(String enteredPin) {
    return enteredPin.length == 6 && enteredPin == _userPin;
  }

  /// Validasi PIN terpusat dengan batas maksimal 3x percobaan salah.
  /// Jika salah >= 3 kali, akun otomatis diblokir sampai verifikasi ulang.
  static bool verifyPinWithLimit(String enteredPin) {
    if (isPinBlockedNotifier.value) return false;
    if (verifyPin(enteredPin)) {
      failedPinAttemptsNotifier.value = 0;
      return true;
    }
    failedPinAttemptsNotifier.value += 1;
    if (failedPinAttemptsNotifier.value >= maxPinAttempts) {
      isPinBlockedNotifier.value = true;
    }
    return false;
  }

  static int get remainingFreeAdminQuota =>
      (freeAdminQuotaLimit - usedFreeAdminCountNotifier.value)
          .clamp(0, freeAdminQuotaLimit);

  static int calculateEwalletAdminFee() => remainingFreeAdminQuota > 0 ? 0 : 500;

  static int calculateBankTransferAdminFee() =>
      remainingFreeAdminQuota > 0 ? 0 : 2000;

  static String normalizePhoneDigits(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) {
      digits = '0${digits.substring(2)}';
    }
    return digits;
  }

  /// Menyamarkan nama menggunakan 'x' sesuai pola contoh: "annisa" -> "annxxx".
  static String maskNameWithX(String rawName) {
    final words = rawName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'Penxxxxx';
    return words.map((word) {
      if (word.length <= 1) return '${word}xx';
      if (word.length <= 3) {
        return '${word[0]}${'x' * (word.length - 1)}';
      }
      if (word.length == 4) {
        return '${word.substring(0, 2)}xx';
      }
      return '${word.substring(0, 3)}${'x' * (word.length - 3)}';
    }).join(' ');
  }

  /// Standar panjang digit nomor seluler Indonesia sesuai jenis provider/operator.
  static ({String operatorName, int minDigits, int maxDigits})?
      operatorSpecForPhone(String rawPhone) {
    final digits = normalizePhoneDigits(rawPhone);
    if (digits.length < 4) return null;
    final prefix4 = digits.substring(0, 4);
    const specMap = <String, ({String operatorName, int minDigits, int maxDigits})>{
      // Telkomsel (standar 10-12 digit; by.U 0851 sampai 13 digit)
      '0811': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0812': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0813': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0821': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0822': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0823': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0852': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0853': (operatorName: 'Telkomsel', minDigits: 10, maxDigits: 12),
      '0851': (operatorName: 'by.U / Telkomsel', minDigits: 10, maxDigits: 13),
      // Indosat Ooredoo (standar 10-12 digit)
      '0814': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      '0815': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      '0816': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      '0855': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      '0856': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      '0857': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      '0858': (operatorName: 'Indosat', minDigits: 10, maxDigits: 12),
      // XL Axiata (standar 10-12 digit)
      '0817': (operatorName: 'XL', minDigits: 10, maxDigits: 12),
      '0818': (operatorName: 'XL', minDigits: 10, maxDigits: 12),
      '0819': (operatorName: 'XL', minDigits: 10, maxDigits: 12),
      '0859': (operatorName: 'XL', minDigits: 10, maxDigits: 12),
      '0877': (operatorName: 'XL', minDigits: 10, maxDigits: 12),
      '0878': (operatorName: 'XL', minDigits: 10, maxDigits: 12),
      // AXIS (standar sampai 13 digit)
      '0831': (operatorName: 'AXIS', minDigits: 10, maxDigits: 13),
      '0832': (operatorName: 'AXIS', minDigits: 10, maxDigits: 13),
      '0833': (operatorName: 'AXIS', minDigits: 10, maxDigits: 13),
      '0838': (operatorName: 'AXIS', minDigits: 10, maxDigits: 13),
      // Tri / 3 (standar sampai 13 digit)
      '0895': (operatorName: 'Tri', minDigits: 10, maxDigits: 13),
      '0896': (operatorName: 'Tri', minDigits: 10, maxDigits: 13),
      '0897': (operatorName: 'Tri', minDigits: 10, maxDigits: 13),
      '0898': (operatorName: 'Tri', minDigits: 10, maxDigits: 13),
      '0899': (operatorName: 'Tri', minDigits: 10, maxDigits: 13),
      // Smartfren (standar 10-12 digit)
      '0881': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0882': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0883': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0884': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0885': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0886': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0887': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0888': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
      '0889': (operatorName: 'Smartfren', minDigits: 10, maxDigits: 12),
    };
    return specMap[prefix4];
  }

  /// Validasi prefix 4 digit operator seluler resmi di Indonesia.
  static bool isValidIndonesianMobilePrefix(String rawPhone) =>
      operatorSpecForPhone(rawPhone) != null;

  /// Validasi nomor HP terpusat sesuai standar panjang digit per provider Indonesia.
  /// Mengembalikan `null` jika valid, atau `'Nomor tidak valid'` jika melanggar ketentuan.
  static String? validateProviderPhone(String rawPhone) {
    final digits = normalizePhoneDigits(rawPhone);
    if (digits.isEmpty) {
      return 'Silakan masukkan nomor handphone terlebih dahulu';
    }
    final spec = operatorSpecForPhone(digits);
    if (spec == null) {
      return 'Nomor tidak valid';
    }
    if (digits.length < spec.minDigits || digits.length > spec.maxDigits) {
      return 'Nomor tidak valid';
    }
    return null;
  }

  /// Mengenali nama pemilik nomor tujuan berdasarkan direktori lokal atau standar provider Indonesia.
  /// Untuk DANA/GoPay/ShopeePay tidak dibatasi harus ada di database selama nomor & panjang digit sesuai provider.
  static String? lookupLocalRecipientName(
    String rawPhone, {
    String merchant = 'DANA',
  }) {
    final normalized = normalizePhoneDigits(rawPhone);
    final spec = operatorSpecForPhone(normalized);
    if (spec == null) return null;
    if (normalized.length < spec.minDigits ||
        normalized.length > spec.maxDigits) {
      return null;
    }

    final myNormalized = normalizePhoneDigits(userPhoneNotifier.value);
    if (normalized.isNotEmpty && normalized == myNormalized) {
      return userNameNotifier.value;
    }

    if (merchant.toLowerCase() == 'xema') {
      const xemaLocalAccounts = <String, String>{
        '085123435656': 'Lisa Arunia',
      };
      return xemaLocalAccounts[normalized];
    }

    const sandboxDirectory = <String, String>{
      '082273013438': 'Annisa Liandes',
      '085189898989': 'Annisa Liandes',
      '081234567890': 'Rina Putri',
      '085711223344': 'Budi Santoso',
    };
    if (sandboxDirectory.containsKey(normalized)) {
      return sandboxDirectory[normalized]!;
    }

    const fallbackNames = <String>[
      'Annisa Rahma',
      'Dewi Lestari',
      'Nadia Pratama',
      'Bagas Saputra',
      'Fajar Nugroho',
      'Tasya Amanda',
      'Rizky Maulana',
      'Putri Wulandari',
    ];
    final hash = normalized.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return fallbackNames[hash % fallbackNames.length];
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
    goldGramsNotifier.value = 0;
    notificationsNotifier.value = _defaultNotifications();
    userNameNotifier.value = 'LISA ARUNIA';
    userEmailNotifier.value = '';
    userPhoneNotifier.value = '0851 2343 5656';
    userAddressNotifier.value = '';
    userAvatarBytesNotifier.value = null;
    userKtpNumberNotifier.value = '';
    userKtpFileNameNotifier.value = null;
    userKtpPhotoBytesNotifier.value = null;
    _userPin = '123456';
    failedPinAttemptsNotifier.value = 0;
    isPinBlockedNotifier.value = false;
    usedFreeAdminCountNotifier.value = 0;
    plnBayarLagiNotifier.value = _defaultPlnBayarLagi();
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

  static String _currentMonthLabel() {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.year}';
  }

  static void withdrawCash({
    required String method,
    required double amount,
    required double adminFee,
    required String date,
    String? targetNumber,
    bool syncToApi = true,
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

    final String currentMonth = _currentMonthLabel();
    if (currentGroups.isNotEmpty && currentGroups.first['month'] == currentMonth) {
      currentGroups.first['items'].insert(0, newTx);
    } else {
      currentGroups.insert(0, {
        'month': currentMonth,
        'items': [newTx],
      });
    }

    transactionsNotifier.value = currentGroups;

    if (syncToApi) {
      unawaited(
        ApiService.submitTransaction(
          type: 'tarik_tunai',
          title: 'Tarik Tunai $method',
          targetNumber: targetNumber,
          provider: method,
          paymentMethod: 'Saldo Xema Wallet',
          amount: amount.toInt(),
          adminFee: adminFee.toInt(),
        ),
      );
    }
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
    if (type == 'ewallet' || type == 'transfer') {
      usedFreeAdminCountNotifier.value += 1;
    }
    recordLocalTransactionOnly(
      title: targetNumber.isEmpty ? title : '$title\n$targetNumber',
      totalAmount: totalAmount,
      deductWallet: isWallet && !isIncome,
      isIncome: isIncome,
    );

    final baseAmount = (totalAmount - adminFee).clamp(1, totalAmount);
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

  /// Menghitung bonus Xema Poin dari pembelian Pulsa/Paket Data (sinkron dengan backend Laravel).
  static int calculatePulsaKuotaPoints(int baseAmount) {
    if (baseAmount <= 0) return 0;
    if (baseAmount < 25000) return 1000;
    if (baseAmount < 50000) return 2500;
    if (baseAmount < 100000) return 5000;
    return 10000;
  }

  /// Menghitung nilai tukar rupiah dari jumlah Xema Poin (10 POIN = Rp 1 / 100.000 POIN = Rp 10.000).
  static String formatPointsAsRupiah(int points) {
    final wholeRupiah = points ~/ 10;
    final remainder = points % 10;
    return 'Rp ${formatRupiah(wholeRupiah)},${remainder}0';
  }

  /// Menukar Xema Poin menjadi saldo wallet secara lokal (untuk mode offline/test).
  static bool redeemPoints({
    required int pointsCost,
    required int cashReward,
  }) {
    if (pointsNotifier.value < pointsCost) {
      return false;
    }
    pointsNotifier.value -= pointsCost;
    recordLocalTransactionOnly(
      title: 'Tukar ${formatRupiah(pointsCost)} Xema Poin\nXema Reward',
      totalAmount: cashReward,
      deductWallet: false,
      isIncome: true,
    );
    final updatedNotifs = List<Map<String, dynamic>>.from(
      notificationsNotifier.value,
    );
    updatedNotifs.insert(0, {
      'title': 'Penukaran Xema Poin Berhasil',
      'body':
          'Penukaran ${formatRupiah(pointsCost)} Xema Poin berhasil! Saldo Rp ${formatRupiah(cashReward)} telah ditambahkan ke Xema Wallet.',
      'date': 'Baru saja',
      'type': 'transaction',
      'is_read': false,
    });
    notificationsNotifier.value = updatedNotifs;
    return true;
  }

  /// Menukar Xema Poin menjadi saldo wallet dengan validasi dan sinkronisasi penuh ke backend MySQL & FCM.
  static Future<({bool ok, String message})> redeemPointsWithBackend({
    required int pointsCost,
    required int cashReward,
  }) async {
    if (pointsNotifier.value < pointsCost) {
      return (
        ok: false,
        message:
            'Poin kamu belum mencukupi (${formatRupiah(pointsNotifier.value)} POIN, butuh ${formatRupiah(pointsCost)} POIN).',
      );
    }

    if (ApiService.authToken != null) {
      return ApiService.redeemXemaPoints(
        pointsCost: pointsCost,
        cashReward: cashReward,
      );
    }

    final ok = redeemPoints(pointsCost: pointsCost, cashReward: cashReward);
    if (ok) {
      unawaited(
        FirebaseService.showLocalNotification(
          title: 'Penukaran Xema Poin Berhasil',
          body:
              'Penukaran ${formatRupiah(pointsCost)} Xema Poin berhasil! Saldo Rp ${formatRupiah(cashReward)} telah ditambahkan ke Xema Wallet.',
        ),
      );
    }
    return (
      ok: ok,
      message: ok
          ? 'Penukaran ${formatRupiah(pointsCost)} POIN berhasil!'
          : 'Poin kamu belum mencukupi.',
    );
  }

  /// Daftar riwayat "Bayar lagi" untuk PLN Token & Tagihan.
  static final ValueNotifier<List<Map<String, String>>> plnBayarLagiNotifier =
      ValueNotifier<List<Map<String, String>>>(_defaultPlnBayarLagi());

  static List<Map<String, String>> _defaultPlnBayarLagi() => [
        {
          'idpel': '45994543223',
          'tipeLayanan': 'PRABAYAR',
          'label': 'PLN Token . LISA ARUNIA',
        },
        {
          'idpel': '171880022135',
          'tipeLayanan': 'PASCABAYAR',
          'label': 'PLN Tagihan . LI** AR*****',
        },
      ];

  /// Menyamarkan nama pelanggan PLN (contoh: "LISA ARUNIA" -> "LI** AR****").
  static String maskCustomerName(String rawName) {
    final words =
        rawName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return 'X***';
    return words.map((word) {
      if (word.length <= 1) return '*';
      if (word.length <= 2) return '${word[0]}*';
      final keep = word.length >= 5 ? 2 : 1;
      final stars = (word.length - keep) < 3 ? 3 : (word.length - keep);
      return '${word.substring(0, keep)}${'*' * stars}';
    }).join(' ');
  }

  /// Menyimpan IDPEL ke daftar "Bayar lagi" PLN sesuai jenis layanan.
  static void recordPlnBayarLagi({
    required String idpel,
    required String tipeLayanan,
    required String label,
  }) {
    final normalizedType = tipeLayanan.toUpperCase();
    final current = List<Map<String, String>>.from(plnBayarLagiNotifier.value);
    current.removeWhere(
      (item) =>
          item['idpel'] == idpel && item['tipeLayanan'] == normalizedType,
    );
    current.insert(0, {
      'idpel': idpel,
      'tipeLayanan': normalizedType,
      'label': label,
    });
    plnBayarLagiNotifier.value = current;
  }

  /// Membersihkan seluruh sesi pengguna lokal & Firebase saat Log Out.
  static Future<void> signOutSession() async {
    await ApiService.clearPersistedSession();
    reset();
    await FirebaseService.signOut();
  }
}
