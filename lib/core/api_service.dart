import 'dart:convert';
import 'dart:io' show File;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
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

class GoldApiError extends StateError {
  GoldApiError(this.statusCode, String message) : super(message);
  final int statusCode;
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
  static bool _notificationsBaselineLoaded = false;
  static final Set<String> _seenNotificationKeys = <String>{};

  @visibleForTesting
  static Future<void> Function({required String title, required String body})?
      debugLocalNotificationHandler;

  @visibleForTesting
  static void resetNotificationTracking() {
    _notificationsBaselineLoaded = false;
    _seenNotificationKeys.clear();
  }

  static Future<void> _showLocalBannerNotification({
    required String title,
    required String body,
  }) async {
    final handler = debugLocalNotificationHandler;
    if (handler != null) {
      await handler(title: title, body: body);
      return;
    }
    await FirebaseService.showLocalNotification(title: title, body: body);
  }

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
    try {
      return await syncFirebaseSession(
        name: name,
        phone: phone,
        authProvider: authProvider,
        birthDate: birthDate,
      ) == 'success';
    } catch (e) {
      debugPrint('ApiService syncFirebaseUser: $e');
      return false;
    }
  }

  static Future<String> syncFirebaseSession({
    String? name,
    String? phone,
    String? pin,
    String? address,
    String? authProvider,
    DateTime? birthDate,
  }) async {
    final idToken = await FirebaseService.currentUser?.getIdToken();
    if (idToken == null) throw StateError('Silakan login kembali.');
    return exchangeFirebaseToken(
      idToken: idToken,
      name: name,
      phone: phone,
      pin: pin,
      address: address,
      authProvider: authProvider,
      birthDate: birthDate,
      fcmToken: FirebaseService.currentFcmToken,
    );
  }

  static Future<String> exchangeFirebaseToken({
    required String idToken,
    String? name,
    String? phone,
    String? pin,
    String? address,
    String? authProvider,
    DateTime? birthDate,
    String? fcmToken,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/firebase-sync'),
          headers: _headers(authenticated: true),
          body: jsonEncode({
            'firebase_id_token': idToken,
            'name': name,
            'phone': phone,
            'pin': pin,
            'address': address,
            'auth_provider': authProvider,
            'fcm_token': fcmToken,
            if (birthDate != null)
              'birth_date':
                  '${birthDate.year.toString().padLeft(4, '0')}-${birthDate.month.toString().padLeft(2, '0')}-${birthDate.day.toString().padLeft(2, '0')}',
          }),
        )
        .timeout(const Duration(seconds: 25));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final status = data['status'];
    if (response.statusCode == 409 && status == 'pin_setup') {
      return status as String;
    }
    if (response.statusCode != 200 || status != 'success') {
      throw StateError(data['message']?.toString() ?? 'Akun Xema belum bisa diaktifkan.');
    }

    authToken = data['token'] as String? ?? authToken;
    if (authToken == null) throw StateError('Sesi Xema tidak tersedia.');
    await persistAuthToken(authToken);
    final user = data['user'] as Map<String, dynamic>?;
    _applyUserSnapshot(user);
    final wallet = user?['wallet'] as Map<String, dynamic>?;
    if (wallet != null) _applyWalletSnapshot(wallet);
    await Future.wait([fetchTransactions(), fetchNotifications()]);
    return 'success';
  }

  static Uint8List? _decodeBase64Image(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    if (value.isEmpty) return null;
    try {
      return base64Decode(value);
    } catch (_) {
      return null;
    }
  }

  static void _applyUserSnapshot(Map<String, dynamic>? user) {
    if (user == null) return;
    WalletService.setUserProfile(
      name: user['name']?.toString(),
      email: user['email']?.toString(),
      phone: user['phone']?.toString(),
      address: user['address']?.toString(),
      clearEmptyPhone: true,
    );

    final ktpNumber = user['ktp_number']?.toString().trim() ?? '';
    final ktpFileName = user['ktp_file_name']?.toString().trim();
    final avatarBytes = _decodeBase64Image(user['avatar_base64']);
    final ktpBytes = _decodeBase64Image(user['ktp_photo_base64']);

    WalletService.setUserMedia(
      ktpNumber: ktpNumber,
      clearKtpNumber: ktpNumber.isEmpty,
      ktpFileName: ktpFileName,
      avatarBytes: avatarBytes,
      clearAvatar: avatarBytes == null,
      ktpPhotoBytes: ktpBytes,
      clearKtpPhoto: ktpBytes == null,
    );
  }

  /// Menyimpan perubahan profil (nama, foto profil, nomor KTP, dan foto KTP) ke backend Laravel.
  static Future<({bool ok, String message})> updateUserProfile({
    String? name,
    String? ktpNumber,
    bool clearKtp = false,
    Uint8List? avatarBytes,
    bool clearAvatar = false,
    Uint8List? ktpPhotoBytes,
    String? ktpFileName,
    bool clearKtpPhoto = false,
  }) async {
    if (authToken == null) {
      return (ok: true, message: 'Perubahan tersimpan secara lokal.');
    }

    try {
      final payload = <String, dynamic>{};
      if (name != null && name.trim().isNotEmpty) {
        payload['name'] = name.trim();
      }
      if (clearKtp) {
        payload['clear_ktp'] = true;
      } else if (ktpNumber != null) {
        payload['ktp_number'] = ktpNumber.trim();
      }
      if (clearAvatar) {
        payload['clear_avatar'] = true;
      } else if (avatarBytes != null) {
        payload['avatar_base64'] = base64Encode(avatarBytes);
      }
      if (clearKtpPhoto) {
        payload['clear_ktp_photo'] = true;
      } else if (ktpPhotoBytes != null) {
        payload['ktp_photo_base64'] = base64Encode(ktpPhotoBytes);
        if (ktpFileName != null && ktpFileName.trim().isNotEmpty) {
          payload['ktp_file_name'] = ktpFileName.trim();
        }
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/profile'),
            headers: _headers(authenticated: true),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['status'] == 'success') {
        final user = data['user'] as Map<String, dynamic>?;
        _applyUserSnapshot(user);
        return (ok: true, message: 'Profil berhasil diperbarui.');
      }

      return (
        ok: false,
        message: data['message']?.toString() ??
            'Perubahan profil belum bisa disimpan ke server.',
      );
    } catch (e) {
      debugPrint('ApiService updateUserProfile: $e');
      return (
        ok: false,
        message: 'Tidak dapat terhubung ke server saat menyimpan profil.',
      );
    }
  }

  static Future<Map<String, dynamic>> gold(String action,
      {Map<String, dynamic>? body}) async {
    final token = authToken;
    if (token == null) throw StateError('Silakan login kembali.');
    final url = Uri.parse('$baseUrl/gold/$action');
    final headers = _headers(authenticated: true);
    final request = body == null
        ? http.get(url, headers: headers)
        : http.post(url, headers: headers, body: jsonEncode(body));
    final response = await request.timeout(const Duration(seconds: 15));
    if (authToken != token || response.statusCode == 401) {
      throw StateError('Silakan login kembali.');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw GoldApiError(response.statusCode, response.statusCode >= 500
          ? 'Layanan emas belum tersedia.'
          : data['message']?.toString() ?? 'Transaksi ditolak.');
    }
    _applyWalletSnapshot(data);
    return data;
  }

  static Future<bool> verifyTransactionPin(String pin) async {
    if (authToken == null) throw StateError('Silakan login kembali.');

    final response = await http
        .post(
          Uri.parse('$baseUrl/auth/pin/verify'),
          headers: _headers(authenticated: true),
          body: jsonEncode({'pin': pin}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) return true;
    if (response.statusCode == 422) return false;
    if (response.statusCode == 401) throw StateError('Silakan login kembali.');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    throw StateError(data['message']?.toString() ?? 'PIN belum bisa diperiksa.');
  }

  static Future<void> updatePin(String currentPin, String newPin) async {
    final response = await http
        .patch(
          Uri.parse('$baseUrl/auth/pin'),
          headers: _headers(authenticated: true),
          body: jsonEncode({'current_pin': currentPin, 'new_pin': newPin}),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      throw StateError(data['message']?.toString() ?? 'PIN belum bisa diperbarui.');
    }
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
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rows = decoded['data'] as List<dynamic>? ?? [];
        final adminTxCount = rows.where((row) {
          final map = row as Map<String, dynamic>;
          final type = (map['type'] ?? '').toString();
          return (type == 'ewallet' || type == 'transfer') &&
              (map['status'] ?? 'success').toString().toLowerCase() == 'success';
        }).length;
        WalletService.usedFreeAdminCountNotifier.value = adminTxCount;

        final items = rows.map<Map<String, dynamic>>((row) {
          final map = row as Map<String, dynamic>;
          final type = (map['type'] ?? '').toString();
          final isIncome = type == 'topup' ||
              type == 'jual_emas' ||
              type == 'redeem_points';
          final paymentStatus = (map['status'] ?? 'success').toString().toLowerCase();
          final isPending = const ['pending', 'processing', 'waiting_payment'].contains(paymentStatus);
          final unsettled = paymentStatus != 'success';
          final total = (map['total_amount'] as num? ?? 0).toInt();
          return {
            'status': unsettled
                ? (isPending ? 'Menunggu pembayaran' : 'Pembayaran gagal')
                : (isIncome ? 'Dana Masuk' : 'Dana Keluar'),
            'title': (map['title'] ?? 'Transaksi Xema').toString(),
            'date': (map['created_at'] ?? '').toString().split('T').first,
            'amount':
                '${unsettled ? '' : (isIncome ? '+' : '-')}Rp ${WalletService.formatRupiah(total)}',
            'isIncome': isIncome,
            'isPending': isPending,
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

  static Future<Map<String, dynamic>?> fetchTransferRules() async {
    if (authToken == null) return null;

    try {
      final response = await http
          .get(Uri.parse('$baseUrl/transfer-rules'), headers: _headers(authenticated: true))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('ApiService fetchTransferRules: $e');
    }
    return null;
  }

  static Future<({Map<String, dynamic>? transaction, String? error})>
      submitBankTransfer({
    required String bank,
    required String accountNumber,
    required int amount,
    required int adminFee,
    required String pin,
    required String requestId,
  }) async {
    if (authToken == null) {
      return (transaction: null, error: 'Silakan login kembali.');
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/transactions'),
            headers: _headers(authenticated: true),
            body: jsonEncode({
              'type': 'transfer',
              'provider': bank,
              'target_number': accountNumber,
              'amount': amount,
              'quoted_admin_fee': adminFee,
              'pin': pin,
              'request_id': requestId,
            }),
          )
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 || response.statusCode == 201) {
        _applyWalletSnapshot(data['wallet'] as Map<String, dynamic>);
        await fetchTransactions();
        await fetchNotifications();
        return (transaction: data['transaction'] as Map<String, dynamic>, error: null);
      }
      if ([401, 409, 422, 429].contains(response.statusCode)) {
        final errors = data['errors'] as Map<String, dynamic>?;
        final firstError = errors == null || errors.isEmpty ? null : errors.values.first;
        return (
          transaction: null,
          error: firstError is List && firstError.isNotEmpty
              ? firstError.first.toString()
              : data['message']?.toString() ?? 'Transfer belum tercatat.',
        );
      }
    } catch (e) {
      debugPrint('ApiService submitBankTransfer: $e');
    }
    return (
      transaction: null,
      error: 'Status transfer belum diketahui. Coba lagi dengan tujuan dan nominal yang sama.',
    );
  }

  static Future<
      ({
        bool ok,
        String message,
        bool alreadyRegistered,
        bool emailRegistered,
        bool phoneRegistered,
      })> sendSignupOtp(String email, {String? phone}) async {
    try {
      final payload = <String, dynamic>{'email': email.trim()};
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone'] = phone.trim();
      }
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/signup-otp/send'),
            headers: _headers(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        return (
          ok: true,
          message: data['message']?.toString() ??
              'Kode OTP 6 digit telah dikirim ke email.',
          alreadyRegistered: false,
          emailRegistered: false,
          phoneRegistered: false,
        );
      }
      return (
        ok: false,
        message: data['message']?.toString() ?? 'Gagal mengirim OTP ke email.',
        alreadyRegistered: data['already_registered'] == true,
        emailRegistered: data['email_registered'] == true,
        phoneRegistered: data['phone_registered'] == true,
      );
    } catch (e) {
      debugPrint('ApiService sendSignupOtp: $e');
      return (
        ok: false,
        message: 'Tidak dapat terhubung ke server untuk mengirim OTP.',
        alreadyRegistered: false,
        emailRegistered: false,
        phoneRegistered: false,
      );
    }
  }

  static Future<({bool ok, String message})> verifySignupOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/signup-otp/verify'),
            headers: _headers(),
            body: jsonEncode({'email': email.trim(), 'otp': otp.trim()}),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        return (
          ok: true,
          message: data['message']?.toString() ?? 'Email berhasil diverifikasi.',
        );
      }
      return (
        ok: false,
        message: data['message']?.toString() ??
            'Kode OTP salah atau sudah kedaluwarsa.',
      );
    } catch (e) {
      debugPrint('ApiService verifySignupOtp: $e');
      return (
        ok: false,
        message: 'Gagal memverifikasi kode OTP ke server.',
      );
    }
  }

  static Future<({bool ok, String message})> syncSignupOrphanFirebase({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/signup-otp/sync-firebase'),
            headers: _headers(),
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        return (
          ok: true,
          message: data['message']?.toString() ?? 'Akun Firebase siap dilanjutkan.',
        );
      }
      return (
        ok: false,
        message: data['message']?.toString() ??
            'Email sudah terdaftar. Silakan langsung Login.',
      );
    } catch (e) {
      debugPrint('ApiService syncSignupOrphanFirebase: $e');
      return (
        ok: false,
        message: 'Gagal menyambungkan akun pendaftaran ke server.',
      );
    }
  }

  static Future<
      ({bool ok, String message, String? email, String? maskedEmail})>
      sendPasswordOtp({
    String? email,
    String? phone,
  }) async {
    try {
      final payload = <String, dynamic>{};
      if (email != null && email.trim().isNotEmpty) {
        payload['email'] = email.trim();
      }
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone'] = phone.trim();
      }
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/password-otp/send'),
            headers: _headers(),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        return (
          ok: true,
          message: data['message']?.toString() ??
              'Kode OTP 6 digit telah dikirim ke email.',
          email: data['email']?.toString(),
          maskedEmail: data['masked_email']?.toString(),
        );
      }
      return (
        ok: false,
        message: data['message']?.toString() ?? 'Gagal mengirim OTP ke email.',
        email: null,
        maskedEmail: null,
      );
    } catch (e) {
      debugPrint('ApiService sendPasswordOtp: $e');
      return (
        ok: false,
        message: 'Tidak dapat terhubung ke server untuk mengirim OTP.',
        email: null,
        maskedEmail: null,
      );
    }
  }

  static Future<({bool ok, String message})> verifyPasswordOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/password-otp/verify'),
            headers: _headers(),
            body: jsonEncode({'email': email.trim(), 'otp': otp.trim()}),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        return (
          ok: true,
          message: data['message']?.toString() ?? 'Kode OTP terverifikasi.',
        );
      }
      return (
        ok: false,
        message: data['message']?.toString() ??
            'Kode OTP salah atau sudah kedaluwarsa.',
      );
    } catch (e) {
      debugPrint('ApiService verifyPasswordOtp: $e');
      return (
        ok: false,
        message: 'Gagal memverifikasi kode OTP ke server.',
      );
    }
  }

  static Future<({bool ok, String message})> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/password-otp/reset'),
            headers: _headers(),
            body: jsonEncode({
              'email': email.trim(),
              'otp': otp.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        return (
          ok: true,
          message: data['message']?.toString() ?? 'Password berhasil diperbarui.',
        );
      }
      return (
        ok: false,
        message:
            data['message']?.toString() ?? 'Gagal memperbarui password.',
      );
    } catch (e) {
      debugPrint('ApiService resetPasswordWithOtp: $e');
      return (
        ok: false,
        message: 'Gagal terhubung ke server untuk reset password.',
      );
    }
  }

  static Future<Map<String, int>?> fetchPulsaPromo() async {
    if (authToken == null) return null;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/pulsa/promo'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'pulsa_success_count':
              (data['pulsa_success_count'] as num?)?.toInt() ?? 0,
          'next_purchase_number':
              (data['next_purchase_number'] as num?)?.toInt() ?? 1,
          'discount_percent':
              (data['discount_percent'] as num?)?.toInt() ?? 0,
        };
      }
    } catch (e) {
      debugPrint('ApiService fetchPulsaPromo: $e');
    }
    return null;
  }

  static Future<Map<String, int>?> fetchCashWithdrawalRules() async {
    if (authToken == null) return null;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/tarik-tunai/rules'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'free_quota_limit': (data['free_quota_limit'] as num?)?.toInt() ?? 20,
          'used_count': (data['used_count'] as num?)?.toInt() ?? 0,
          'remaining_free_quota':
              (data['remaining_free_quota'] as num?)?.toInt() ?? 20,
          'standard_admin_fee':
              (data['standard_admin_fee'] as num?)?.toInt() ?? 4000,
          'current_admin_fee':
              (data['current_admin_fee'] as num?)?.toInt() ?? 0,
        };
      }
    } catch (e) {
      debugPrint('ApiService fetchCashWithdrawalRules: $e');
    }
    return null;
  }

  static Future<({Map<String, dynamic>? transaction, String? error})>
      submitCashWithdrawal({
    required String method,
    required int amount,
    required int adminFee,
    required String pin,
    required String requestId,
  }) async {
    if (authToken == null) {
      return (transaction: null, error: 'Silakan login kembali.');
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/transactions'),
            headers: _headers(authenticated: true),
            body: jsonEncode({
              'type': 'tarik_tunai',
              'provider': method,
              'amount': amount,
              'quoted_admin_fee': adminFee,
              'pin': pin,
              'request_id': requestId,
            }),
          )
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 || response.statusCode == 201) {
        _applyWalletSnapshot(data['wallet'] as Map<String, dynamic>);
        await fetchTransactions();
        await fetchNotifications();
        return (
          transaction: data['transaction'] as Map<String, dynamic>,
          error: null,
        );
      }
      if ([401, 409, 422, 429].contains(response.statusCode)) {
        final errors = data['errors'] as Map<String, dynamic>?;
        final firstError =
            errors == null || errors.isEmpty ? null : errors.values.first;
        return (
          transaction: null,
          error: firstError is List && firstError.isNotEmpty
              ? firstError.first.toString()
              : data['message']?.toString() ?? 'Tarik tunai gagal diproses.',
        );
      }
    } catch (e) {
      debugPrint('ApiService submitCashWithdrawal: $e');
    }
    return (
      transaction: null,
      error: 'Status tarik tunai belum diketahui. Coba lagi.',
    );
  }

  static Future<String?> fetchMidtransMerchantId({String? reference}) async {
    if (authToken == null) return null;
    try {
      final cleanRef = reference?.trim() ?? '';
      final uri = Uri.parse('$baseUrl/transactions/midtrans/merchant-id').replace(
        queryParameters: cleanRef.isNotEmpty ? {'reference': cleanRef} : null,
      );
      final response = await http
          .get(uri, headers: _headers(authenticated: true))
          .timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return null;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final merchantId = data['merchant_id']?.toString().trim() ?? '';
      return merchantId.isNotEmpty ? merchantId : null;
    } catch (e) {
      debugPrint('ApiService fetchMidtransMerchantId: $e');
      return null;
    }
  }

  static Future<String> checkMidtransTopup({String? reference}) async {
    if (authToken == null) return 'unavailable';
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/topups/midtrans/check'),
            headers: _headers(authenticated: true),
            body: jsonEncode({'reference': reference}),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return 'unavailable';
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final wallet = data['wallet'] as Map<String, dynamic>?;
      if (wallet != null) _applyWalletSnapshot(wallet);
      await Future.wait([fetchTransactions(), fetchNotifications()]);
      return data['status'] as String? ?? 'unavailable';
    } catch (e) {
      debugPrint('ApiService checkMidtransTopup: $e');
      return 'unavailable';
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
      final usesGateway = paymentMethod == 'Midtrans Sandbox Gateway' ||
          (metadata?['await_payment'] == true);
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
          .timeout(Duration(seconds: usesGateway ? 15 : 6));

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
      debugPrint(
        'ApiService submitTransaction HTTP ${response.statusCode}: ${response.body}',
      );
    } catch (e) {
      debugPrint('ApiService submitTransaction fallback: $e');
    }
    return null;
  }

  /// Mengecek status pembayaran transaksi di backend (pending / success / failed).
  static Future<String?> fetchTransactionStatus(int transactionId) async {
    if (authToken == null) return null;

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/transactions/$transactionId/status'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final tx = decoded['transaction'] as Map<String, dynamic>?;
        final wallet = decoded['wallet'] as Map<String, dynamic>?;
        final status = tx?['status']?.toString().toLowerCase();
        if (status == 'success' && wallet != null) {
          _applyWalletSnapshot(wallet);
          await fetchTransactions();
          await fetchNotifications();
        }
        return status;
      }
    } catch (e) {
      debugPrint('ApiService fetchTransactionStatus error: $e');
    }
    return null;
  }

  static Future<({Map<String, dynamic>? transaction, String? error})>
      confirmCashWithdrawal(int transactionId) async {
    if (authToken == null) {
      return (transaction: null, error: 'Silakan login kembali.');
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/transactions/$transactionId/confirm-withdrawal'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        final wallet = data['wallet'] as Map<String, dynamic>?;
        if (wallet != null) {
          _applyWalletSnapshot(wallet);
        }
        await fetchTransactions();
        await fetchNotifications();
        return (
          transaction: data['transaction'] as Map<String, dynamic>?,
          error: null,
        );
      }
      return (
        transaction: null,
        error: data['message']?.toString() ?? 'Gagal mengonfirmasi penarikan.',
      );
    } catch (e) {
      debugPrint('ApiService confirmCashWithdrawal: $e');
      return (
        transaction: null,
        error: 'Gagal terhubung ke server untuk konfirmasi.',
      );
    }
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
          .timeout(const Duration(seconds: 10));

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
          .timeout(const Duration(seconds: 10));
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

  static Future<void> fetchWallet() async {
    if (authToken == null) return;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/wallet'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final wallet = data['wallet'] as Map<String, dynamic>?;
        if (wallet != null) {
          _applyWalletSnapshot(wallet);
        }
      }
    } catch (e) {
      debugPrint('ApiService fetchWallet error: $e');
    }
  }

  static Future<({bool ok, String message})> redeemXemaPoints({
    required int pointsCost,
    int? cashReward,
  }) async {
    if (authToken == null) {
      return (ok: false, message: 'Silakan login kembali.');
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/wallet/redeem-points'),
            headers: _headers(authenticated: true),
            body: jsonEncode({'points_cost': pointsCost}),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final wallet = data['wallet'] as Map<String, dynamic>?;
      if (wallet != null) {
        _applyWalletSnapshot(wallet);
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final results = await Future.wait<dynamic>([
          fetchTransactions(),
          fetchNotifications(),
        ]);
        final emittedNotifs = results[1] as int;
        if (emittedNotifs == 0) {
          final tx = data['transaction'] as Map<String, dynamic>?;
          final resolvedCash = (tx?['total_amount'] as num?)?.toInt() ??
              cashReward ??
              (pointsCost ~/ 10);
          await _showLocalBannerNotification(
            title: 'Penukaran Xema Poin Berhasil',
            body:
                'Penukaran ${WalletService.formatRupiah(pointsCost)} Xema Poin berhasil! Saldo Rp ${WalletService.formatRupiah(resolvedCash)} telah ditambahkan ke Xema Wallet.',
          );
        }
        return (
          ok: true,
          message: data['message']?.toString() ?? 'Penukaran Xema Poin berhasil!',
        );
      }

      return (
        ok: false,
        message: data['message']?.toString() ?? 'Penukaran Xema Poin gagal.',
      );
    } catch (e) {
      debugPrint('ApiService redeemXemaPoints error: $e');
      return (
        ok: false,
        message: 'Tidak dapat terhubung ke server Xema saat menukar poin.',
      );
    }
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
    final gold = double.tryParse(wallet['gold_grams'].toString());
    if (gold != null && gold >= 0) {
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

  /// Menerapkan daftar notifikasi dari server ke Inbox dan memunculkan banner lokal
  /// di HP untuk notifikasi baru yang belum pernah terlihat di sesi aktif.
  @visibleForTesting
  static Future<int> applyNotificationsResponse(List<dynamic> rows) async {
    final list = <Map<String, dynamic>>[];
    final pendingPopups = <({String title, String body})>[];
    final wasBaselineLoaded = _notificationsBaselineLoaded;

    for (final row in rows) {
      if (row is! Map) continue;
      final map = Map<String, dynamic>.from(row);
      final title = (map['title'] ?? 'Notifikasi Xema').toString();
      final body = (map['body'] ?? '').toString();
      final createdAt = (map['created_at'] ?? '').toString();
      final key = map['id']?.toString() ?? '$title|$body|$createdAt';
      final isRead = map['is_read'] == true;

      list.add({
        'title': title,
        'body': body,
        'date': createdAt.split('T').first,
        'type': (map['type'] ?? 'info').toString(),
        'is_read': map['is_read'] ?? true,
      });

      final isNew = _seenNotificationKeys.add(key);
      if (wasBaselineLoaded && isNew && !isRead && pendingPopups.length < 2) {
        pendingPopups.add((title: title, body: body));
      }
    }

    _notificationsBaselineLoaded = true;
    WalletService.notificationsNotifier.value = list;

    for (final item in pendingPopups) {
      await _showLocalBannerNotification(title: item.title, body: item.body);
    }
    return pendingPopups.length;
  }

  /// Mengambil daftar notifikasi push dari Laravel (`push_notifications`) ke Inbox HP.
  static Future<int> fetchNotifications() async {
    if (authToken == null) return 0;
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/notifications'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final rows = decoded['data'] as List<dynamic>? ?? [];
        return await applyNotificationsResponse(rows);
      }
    } catch (e) {
      debugPrint('ApiService fetchNotifications error: $e');
    }
    return 0;
  }

  /// Inquiry tagihan atau token PLN ke backend (`POST /api/pln/inquiry`).
  static Future<PlnInquiryResult> plnInquiry({
    required String idpel,
    required String tipeLayanan,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/pln/inquiry'),
            headers: _headers(),
            body: jsonEncode({
              'idpel': idpel,
              'tipe_layanan': tipeLayanan,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && decoded['data'] is Map<String, dynamic>) {
        final data = decoded['data'] as Map<String, dynamic>;
        return PlnInquiryResult(
          success: true,
          idpel: (data['idpel'] ?? idpel).toString(),
          namaPelangganMasked: (data['nama_pelanggan_masked'] ?? '').toString(),
          tarifDaya: (data['tarif_daya'] ?? 'R1/900').toString(),
          tipeLayanan: (data['tipe_layanan'] ?? tipeLayanan).toString(),
          periodeTagihan: data['periode_tagihan']?.toString(),
          jumlahLembar: (data['jumlah_lembar'] as num? ?? 0).toInt(),
          nominalTagihan: (data['nominal_tagihan'] as num? ?? 0).toInt(),
          denda: (data['denda'] as num? ?? 0).toInt(),
          adminBank: (data['admin_bank'] as num? ?? 1500).toInt(),
          totalBayar: (data['total_bayar'] as num? ?? 0).toInt(),
        );
      }

      return PlnInquiryResult(
        success: false,
        idpel: idpel,
        tipeLayanan: tipeLayanan,
        errorCode: decoded['code']?.toString(),
        errorMessage: decoded['message']?.toString() ??
            'Gagal melakukan inquiry PLN (${response.statusCode}).',
      );
    } catch (e) {
      debugPrint('ApiService plnInquiry error: $e');
      return PlnInquiryResult(
        success: false,
        idpel: idpel,
        tipeLayanan: tipeLayanan,
        errorCode: 'NETWORK_ERROR',
        errorMessage:
            'Tidak dapat terhubung ke server PLN. Pastikan backend Laravel sedang berjalan.',
      );
    }
  }

  /// Membuat transaksi PLN (`POST /api/pln/checkout`).
  static Future<PlnCheckoutResult> plnCheckout({
    required String idpel,
    required String tipeLayanan,
    int? nominal,
    String? paymentMethod,
    String? channel,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/pln/checkout'),
            headers: _headers(authenticated: authToken != null),
            body: jsonEncode({
              'idpel': idpel,
              'tipe_layanan': tipeLayanan,
              if (nominal != null) 'nominal': nominal,
              if (paymentMethod != null) 'payment_method': paymentMethod,
              if (channel != null) 'channel': channel,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded['transaction'] is Map<String, dynamic>) {
        final tx = decoded['transaction'] as Map<String, dynamic>;
        return PlnCheckoutResult(
          success: true,
          orderId: (tx['order_id'] ?? '').toString(),
          idpel: (tx['idpel'] ?? idpel).toString(),
          tipeLayanan: (tx['tipe_layanan'] ?? tipeLayanan).toString(),
          nominal: (tx['nominal'] as num? ?? 0).toInt(),
          adminBank: (tx['admin_bank'] as num? ?? 1500).toInt(),
          totalBayar: (tx['total_bayar'] as num? ?? 0).toInt(),
          status: (tx['status'] ?? 'PENDING').toString(),
          tokenStroom: tx['token_stroom']?.toString(),
          nomorReferensi: tx['nomor_referensi']?.toString(),
          midtransSnapToken: tx['midtrans_snap_token']?.toString(),
          midtransRedirectUrl: tx['midtrans_redirect_url']?.toString(),
        );
      }

      return PlnCheckoutResult(
        success: false,
        errorMessage: decoded['message']?.toString() ??
            'Checkout PLN gagal (${response.statusCode}).',
      );
    } catch (e) {
      debugPrint('ApiService plnCheckout error: $e');
      return const PlnCheckoutResult(
        success: false,
        errorMessage:
            'Gagal terhubung ke server checkout PLN. Periksa koneksi backend.',
      );
    }
  }

  /// Mengecek status transaksi PLN (`GET /api/pln/transactions/{orderId}/status`).
  static Future<PlnStatusResult?> plnTransactionStatus(String orderId) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/pln/transactions/$orderId/status'),
            headers: _headers(authenticated: authToken != null),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final tx = decoded['transaction'] as Map<String, dynamic>?;
        if (tx != null) {
          return PlnStatusResult(
            orderId: (tx['order_id'] ?? orderId).toString(),
            status: (tx['status'] ?? 'PENDING').toString().toUpperCase(),
            tokenStroom: tx['token_stroom']?.toString(),
            nomorReferensi: tx['nomor_referensi']?.toString(),
            nominal: (tx['nominal'] as num? ?? 0).toInt(),
            adminBank: (tx['admin_bank'] as num? ?? 1500).toInt(),
            totalBayar: (tx['total_bayar'] as num? ?? 0).toInt(),
          );
        }
      }
    } catch (e) {
      debugPrint('ApiService plnTransactionStatus error: $e');
    }
    return null;
  }

  static Future<File?> _sessionFile() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory()
          .timeout(const Duration(milliseconds: 500));
      return File('${dir.path}/xema_session.json');
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan token sesi Xema secara lokal agar pengguna tetap masuk saat membuka ulang aplikasi.
  static Future<void> persistAuthToken(String? token) async {
    final trimmed = token?.trim();
    try {
      final file = await _sessionFile();
      if (file == null) return;
      if (trimmed == null || trimmed.isEmpty) {
        if (await file.exists()) await file.delete();
        return;
      }
      await file.writeAsString(jsonEncode({'auth_token': trimmed}));
    } catch (e) {
      debugPrint('ApiService persistAuthToken: $e');
    }
  }

  /// Menghapus token sesi Xema dari memori dan penyimpanan lokal saat Log Out.
  static Future<void> clearPersistedSession() async {
    authToken = null;
    resetNotificationTracking();
    await persistAuthToken(null);
  }

  /// Memulihkan sesi login terakhir yang tersimpan tanpa memaksa login ulang.
  static Future<bool> restoreSession() async {
    try {
      var savedToken = authToken?.trim();
      if (savedToken == null || savedToken.isEmpty) {
        final file = await _sessionFile();
        if (file != null && await file.exists()) {
          final raw = await file.readAsString();
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            final token = decoded['auth_token']?.toString().trim();
            if (token != null && token.isNotEmpty) {
              savedToken = token;
            }
          }
        }
      }

      if (savedToken == null || savedToken.isEmpty) {
        return false;
      }

      authToken = savedToken;
      final response = await http
          .get(
            Uri.parse('$baseUrl/auth/me'),
            headers: _headers(authenticated: true),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          final user = data['user'] as Map<String, dynamic>?;
          if (user != null) {
            _applyUserSnapshot(user);
            final wallet = user['wallet'] as Map<String, dynamic>?;
            if (wallet != null) _applyWalletSnapshot(wallet);
            await Future.wait([fetchTransactions(), fetchNotifications()]);
            return true;
          }
        }
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        try {
          final refreshedIdToken =
              await FirebaseService.currentUser?.getIdToken(true);
          if (refreshedIdToken != null && refreshedIdToken.isNotEmpty) {
            final syncStatus =
                await exchangeFirebaseToken(idToken: refreshedIdToken);
            if (syncStatus == 'success') {
              return true;
            }
          }
        } catch (_) {}
        await clearPersistedSession();
        return false;
      }

      return false;
    } catch (e) {
      debugPrint('ApiService restoreSession: $e');
      return false;
    }
  }
}

class PlnInquiryResult {
  final bool success;
  final String idpel;
  final String namaPelangganMasked;
  final String tarifDaya;
  final String tipeLayanan;
  final String? periodeTagihan;
  final int jumlahLembar;
  final int nominalTagihan;
  final int denda;
  final int adminBank;
  final int totalBayar;
  final String? errorCode;
  final String? errorMessage;

  const PlnInquiryResult({
    required this.success,
    required this.idpel,
    this.namaPelangganMasked = '',
    this.tarifDaya = 'R1/900',
    required this.tipeLayanan,
    this.periodeTagihan,
    this.jumlahLembar = 0,
    this.nominalTagihan = 0,
    this.denda = 0,
    this.adminBank = 1500,
    this.totalBayar = 0,
    this.errorCode,
    this.errorMessage,
  });
}

class PlnCheckoutResult {
  final bool success;
  final String orderId;
  final String idpel;
  final String tipeLayanan;
  final int nominal;
  final int adminBank;
  final int totalBayar;
  final String status;
  final String? tokenStroom;
  final String? nomorReferensi;
  final String? midtransSnapToken;
  final String? midtransRedirectUrl;
  final String? errorMessage;

  const PlnCheckoutResult({
    required this.success,
    this.orderId = '',
    this.idpel = '',
    this.tipeLayanan = '',
    this.nominal = 0,
    this.adminBank = 1500,
    this.totalBayar = 0,
    this.status = 'PENDING',
    this.tokenStroom,
    this.nomorReferensi,
    this.midtransSnapToken,
    this.midtransRedirectUrl,
    this.errorMessage,
  });
}

class PlnStatusResult {
  final String orderId;
  final String status;
  final String? tokenStroom;
  final String? nomorReferensi;
  final int nominal;
  final int adminBank;
  final int totalBayar;

  const PlnStatusResult({
    required this.orderId,
    required this.status,
    this.tokenStroom,
    this.nomorReferensi,
    this.nominal = 0,
    this.adminBank = 1500,
    this.totalBayar = 0,
  });
}
