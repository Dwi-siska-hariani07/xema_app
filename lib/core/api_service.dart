import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'firebase_service.dart';
import 'wallet_service.dart';

class RecipientLookupResult {
  final bool found;
  final bool validPrefix;
  final String? maskedName;
  final String message;

  const RecipientLookupResult({
    required this.found,
    required this.validPrefix,
    this.maskedName,
    required this.message,
  });
}

/// Jembatan REST API antara aplikasi Flutter Xema dan Backend Laravel (`db_xema`).
class ApiService {
  ApiService._();

  /// Alamat default untuk Android Emulator adalah `10.0.2.2:8000`.
  /// Jika dijalankan di HP fisik via WiFi yang sama, jalankan dengan `--dart-define=XEMA_API_URL=http://<IP_LAPTOP>:8000/api`.
  static const String baseUrl = String.fromEnvironment(
    'XEMA_API_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  static String? authToken;

  static Map<String, String> _headers({bool authenticated = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (authenticated && authToken != null) {
      headers['Authorization'] = 'Bearer $authToken';
    }
    return headers;
  }

  /// Menyinkronkan akun Firebase (Email/Google) ke tabel `users` & `wallets` di MySQL Laravel.
  static Future<bool> syncFirebaseUser({
    required String firebaseUid,
    required String email,
    String? name,
    String? phone,
    String authProvider = 'email',
    DateTime? birthDate,
  }) async {
    WalletService.setUserProfile(
      name: name,
      email: email,
      phone: phone,
    );
    if (!FirebaseService.isReady) return false;

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/firebase-sync'),
            headers: _headers(),
            body: jsonEncode({
              'firebase_uid': firebaseUid,
              'email': email,
              'name': name,
              'phone': phone,
              'auth_provider': authProvider,
              'fcm_token': FirebaseService.currentFcmToken,
              if (birthDate != null)
                'birth_date':
                    '${birthDate.year.toString().padLeft(4, '0')}-${birthDate.month.toString().padLeft(2, '0')}-${birthDate.day.toString().padLeft(2, '0')}',
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        authToken = data['token'] as String?;

        final user = data['user'] as Map<String, dynamic>?;
        if (user != null) {
          WalletService.setUserProfile(
            name: user['name']?.toString(),
            email: user['email']?.toString(),
            phone: user['phone']?.toString(),
          );
        }
        final wallet = user?['wallet'] as Map<String, dynamic>?;
        if (wallet != null) {
          _applyWalletSnapshot(wallet);
        }
        await fetchTransactions();
        await fetchNotifications();
        return true;
      }
    } catch (e) {
      debugPrint('ApiService syncFirebaseUser fallback (offline/server off): $e');
    }
    return false;
  }

  /// Mengambil daftar riwayat transaksi terbaru dari database `db_xema`.
  static Future<void> fetchTransactions() async {
    if (authToken == null) return;

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/transactions'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rows = decoded['data'] as List<dynamic>? ?? [];
        final adminTxCount = rows.where((row) {
          final map = row as Map<String, dynamic>;
          final type = (map['type'] ?? '').toString();
          return type == 'ewallet' || type == 'transfer';
        }).length;
        WalletService.usedFreeAdminCountNotifier.value = adminTxCount;
        if (rows.isEmpty) return;

        final items = rows.map<Map<String, dynamic>>((row) {
          final map = row as Map<String, dynamic>;
          final type = (map['type'] ?? '').toString();
          final isIncome = type == 'topup' || type == 'jual_emas';
          final total = (map['total_amount'] as num? ?? 0).toInt();
          return {
            'status': isIncome ? 'Dana Masuk' : 'Dana Keluar',
            'title': (map['title'] ?? 'Transaksi Xema').toString(),
            'date': (map['created_at'] ?? '').toString().split('T').first,
            'amount':
                '${isIncome ? '+' : '-'}Rp ${WalletService.formatRupiah(total)}',
            'isIncome': isIncome,
          };
        }).toList();

        WalletService.transactionsNotifier.value = [
          {
            'month': 'Terbaru (Database)',
            'items': items,
          },
        ];
      }
    } catch (e) {
      debugPrint('ApiService fetchTransactions error: $e');
    }
  }

  /// Mencatat transaksi baru (Pulsa, Kuota, Topup, Transfer, Tarik Tunai) ke Laravel & MySQL `db_xema`.
  static Future<Map<String, dynamic>?> submitTransaction({
    required String type,
    required String title,
    String? targetNumber,
    String? provider,
    required String paymentMethod,
    required int amount,
    int adminFee = 0,
    Map<String, dynamic>? metadata,
  }) async {
    if (authToken == null) return null;

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/transactions'),
            headers: _headers(authenticated: true),
            body: jsonEncode({
              'type': type,
              'title': title,
              'target_number': targetNumber,
              'provider': provider,
              'payment_method': paymentMethod,
              'amount': amount,
              'admin_fee': adminFee,
              'metadata': metadata,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final wallet = data['wallet'] as Map<String, dynamic>?;
        if (wallet != null) {
          _applyWalletSnapshot(wallet);
        }
        await fetchTransactions();
        await fetchNotifications();
        return data;
      }
    } catch (e) {
      debugPrint('ApiService submitTransaction fallback: $e');
    }
    return null;
  }

  /// Mengambil tarif ongkos kirim ekspedisi dari Laravel REST API.
  static Future<List<Map<String, dynamic>>> fetchShippingRates({
    String originCity = 'Jakarta Pusat',
    required String destinationCity,
    int weightGram = 500,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/shipments/rates'),
            headers: _headers(),
            body: jsonEncode({
              'origin_city': originCity,
              'destination_city': destinationCity,
              'weight_gram': weightGram,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = data['rates'] as List<dynamic>? ?? [];
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('ApiService fetchShippingRates error: $e');
    }
    return [];
  }

  /// Mengambil daftar pengiriman (Ekspedisi & Maps) milik pengguna dari Laravel.
  static Future<List<Map<String, dynamic>>> fetchShipments() async {
    if (authToken == null) return [];
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/shipments'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final list = data['data'] as List<dynamic>? ?? [];
        return list.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('ApiService fetchShipments error: $e');
    }
    return [];
  }

  /// Membuat pengiriman ekspedisi baru dengan koordinat peta ke tabel `shipments`.
  static Future<Map<String, dynamic>?> createShipment({
    required String itemName,
    required String courier,
    required String service,
    required String originCity,
    required String destinationCity,
    required String destinationAddress,
    required double latitude,
    required double longitude,
    required int weightGram,
    required int shippingCost,
    required String etd,
  }) async {
    if (authToken == null) return null;
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/shipments'),
            headers: _headers(authenticated: true),
            body: jsonEncode({
              'item_name': itemName,
              'courier': courier,
              'service': service,
              'origin_city': originCity,
              'destination_city': destinationCity,
              'destination_address': destinationAddress,
              'latitude': latitude,
              'longitude': longitude,
              'weight_gram': weightGram,
              'shipping_cost': shippingCost,
              'etd': etd,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('ApiService createShipment error: $e');
    }
    return null;
  }

  static void _applyWalletSnapshot(Map<String, dynamic> wallet) {
    if (wallet['balance'] != null) {
      WalletService.saldoNotifier.value =
          (wallet['balance'] as num).toDouble();
    }
    if (wallet['xema_points'] != null) {
      WalletService.pointsNotifier.value =
          (wallet['xema_points'] as num).toInt();
    }
    final gold = (wallet['gold_grams'] as num?)?.toDouble() ?? 0.0;
    if (gold > 0) {
      WalletService.goldGramsNotifier.value = gold;
    }
  }

  /// Memvalidasi prefix & batas panjang digit sesuai provider Indonesia, lalu mengecek akun tujuan di Laravel `db_xema`.
  static Future<RecipientLookupResult> lookupRecipient({
    required String rawPhone,
    String merchant = 'DANA',
  }) async {
    final normalized = WalletService.normalizePhoneDigits(rawPhone);
    if (normalized.length < 4) {
      return RecipientLookupResult(
        found: false,
        validPrefix: false,
        message: 'Nomor $merchant minimal 10 digit.',
      );
    }

    final spec = WalletService.operatorSpecForPhone(normalized);
    if (spec == null) {
      return const RecipientLookupResult(
        found: false,
        validPrefix: false,
        message: 'Nomor ini tidak ditemukan',
      );
    }

    if (normalized.length < spec.minDigits) {
      return RecipientLookupResult(
        found: false,
        validPrefix: true,
        message: 'Nomor $merchant minimal ${spec.minDigits} digit.',
      );
    }

    if (normalized.length > spec.maxDigits) {
      return const RecipientLookupResult(
        found: false,
        validPrefix: true,
        message: 'Nomor ini tidak ditemukan',
      );
    }

    if (authToken != null) {
      try {
        final uri = Uri.parse(
          '$baseUrl/wallet/lookup?phone=${Uri.encodeQueryComponent(normalized)}&merchant=${Uri.encodeQueryComponent(merchant)}',
        );
        final response = await http
            .get(uri, headers: _headers(authenticated: true))
            .timeout(const Duration(seconds: 4));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final isFound = data['found'] == true;
          final rawName = (data['name'] ?? '').toString().trim();
          final msg = (data['message'] ?? '').toString().trim();
          return RecipientLookupResult(
            found: isFound && rawName.isNotEmpty,
            validPrefix: data['valid_prefix'] != false,
            maskedName: isFound && rawName.isNotEmpty
                ? WalletService.maskNameWithX(rawName)
                : null,
            message: msg.isNotEmpty
                ? msg
                : (isFound
                    ? 'Akun $merchant ditemukan.'
                    : 'Akun $merchant tidak terdaftar.'),
          );
        }
      } catch (e) {
        debugPrint('ApiService lookupRecipient fallback: $e');
      }
    }

    final localName = WalletService.lookupLocalRecipientName(
      normalized,
      merchant: merchant,
    );
    if (localName != null && localName.isNotEmpty) {
      return RecipientLookupResult(
        found: true,
        validPrefix: true,
        maskedName: WalletService.maskNameWithX(localName),
        message: 'Akun $merchant ditemukan.',
      );
    }

    return const RecipientLookupResult(
      found: false,
      validPrefix: true,
      message: 'Nomor ini tidak ditemukan',
    );
  }

  /// Mengambil daftar notifikasi push dari Laravel (`push_notifications`) ke Inbox HP.
  static Future<void> fetchNotifications() async {
    if (authToken == null) return;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/notifications'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rows = decoded['data'] as List<dynamic>? ?? [];
        final adminTxCount = rows.where((row) {
          final map = row as Map<String, dynamic>;
          final type = (map['type'] ?? '').toString();
          return type == 'ewallet' || type == 'transfer';
        }).length;
        WalletService.usedFreeAdminCountNotifier.value = adminTxCount;
        if (rows.isEmpty) return;

        final list = rows.map<Map<String, dynamic>>((row) {
          final map = row as Map<String, dynamic>;
          return {
            'title': (map['title'] ?? 'Notifikasi Xema').toString(),
            'body': (map['body'] ?? '').toString(),
            'date': (map['created_at'] ?? '').toString().split('T').first,
            'type': (map['type'] ?? 'info').toString(),
            'is_read': map['is_read'] ?? true,
          };
        }).toList();
        WalletService.notificationsNotifier.value = list;
      }
    } catch (e) {
      debugPrint('ApiService fetchNotifications error: $e');
    }
  }
}
