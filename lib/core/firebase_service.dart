import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Handler untuk pesan Push Notification saat aplikasi di background / tertutup.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM Background Message: ${message.messageId}');
}

/// Layanan terpusat Firebase untuk Autentikasi (Email & Google) dan Push Notification (FCM).
class FirebaseService {
  FirebaseService._();

  static const String _googleServerClientId =
      '492027728117-bd1da0q2p01vahu5slfnsasfpcg2eblr.apps.googleusercontent.com';

  static const AndroidNotificationChannel _highImportanceChannel =
      AndroidNotificationChannel(
    'xema_high_importance_channel',
    'Notifikasi Xema',
    description: 'Notifikasi transaksi dan informasi akun Xema App',
    importance: Importance.max,
  );

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static bool _isInitialized = false;
  static bool _googleInitialized = false;
  static String? currentFcmToken;

  /// Mengetahui apakah Firebase Core sudah aktif (false di lingkungan unit/widget test).
  static bool get isReady => Firebase.apps.isNotEmpty;

  /// Mengambil pengguna Firebase yang sedang aktif jika sudah terinisialisasi.
  static User? get currentUser => isReady ? FirebaseAuth.instance.currentUser : null;

  /// Inisialisasi Firebase Core, Push Notification (FCM), dan Local Notification Channel.
  static Future<void> initialize() async {
    if (_isInitialized) return;

    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _setupPushNotifications();
    _isInitialized = true;
  }

  static Future<void> _setupPushNotifications() async {
    final messaging = FirebaseMessaging.instance;

    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('FCM Permission status: ${settings.authorizationStatus}');

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _localNotifications.initialize(settings: initSettings);

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_highImportanceChannel);

    messaging.onRegistered.listen((newToken) {
      currentFcmToken = newToken;
      debugPrint('=== XEMA FCM TOKEN ===');
      debugPrint(newToken);
      debugPrint('======================');
    });

    try {
      await messaging.register();
    } catch (e) {
      debugPrint('Gagal registrasi FCM token: $e');
    }

    // Tampilkan notifikasi pop-up saat aplikasi sedang dibuka (foreground).
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification == null) return;

      final title = notification.title ?? 'Xema App';
      final body = notification.body ?? '';
      _localNotifications.show(
        id: title.hashCode ^ body.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _highImportanceChannel.id,
            _highImportanceChannel.name,
            channelDescription: _highImportanceChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    });
  }

  /// Menampilkan pop-up notifikasi langsung di perangkat Android saat penukaran poin atau transaksi berhasil.
  static Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb || !isReady) return;
    try {
      await _localNotifications.show(
        id: title.hashCode ^ body.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _highImportanceChannel.id,
            _highImportanceChannel.name,
            channelDescription: _highImportanceChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi lokal: $e');
    }
  }

  static Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _googleServerClientId,
    );
    _googleInitialized = true;
  }

  /// Registrasi akun baru menggunakan Email dan Password di Firebase Authentication.
  static Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) {
    return FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Mendaftarkan email baru di Firebase Auth, atau mengklaim ulang akun Firebase yatim
  /// jika email sudah lolos verifikasi OTP pendaftaran namun belum tercatat di MySQL.
  static Future<UserCredential> registerOrClaimVerifiedEmail({
    required String email,
    required String password,
    required Future<({bool ok, String message})> Function({
      required String email,
      required String password,
    })
        syncOrphanPassword,
  }) async {
    try {
      return await registerWithEmail(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;

      try {
        return await signInWithEmail(email: email, password: password);
      } on FirebaseAuthException catch (signInErr) {
        if (signInErr.code != 'wrong-password' &&
            signInErr.code != 'invalid-credential') {
          rethrow;
        }
        final syncRes = await syncOrphanPassword(
          email: email.trim(),
          password: password,
        );
        if (!syncRes.ok) {
          throw StateError(syncRes.message);
        }
        return await signInWithEmail(email: email, password: password);
      }
    }
  }

  /// Login menggunakan Email dan Password di Firebase Authentication.
  static Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) {
    return FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Login / Registrasi menggunakan Akun Google (OAuth 2.0 via GoogleSignIn v7).
  /// Mengembalikan `null` jika pengguna membatalkan popup pemilihan akun Google.
  static Future<UserCredential?> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    try {
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();

      final String? idToken = account.authentication.idToken;
      final authorization = await account.authorizationClient
          .authorizationForScopes(const <String>['email', 'profile']);

      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'missing-google-id-token',
          message: 'Token Google tidak ditemukan. Pastikan SHA-1 sudah sesuai.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: authorization?.accessToken,
      );

      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }

  /// Keluar dari sesi Firebase dan Google Sign-In.
  static Future<void> signOut() async {
    if (!isReady) return;
    await FirebaseAuth.instance.signOut();
    if (_googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
  }

  static Future<void> requireVerifiedEmail({bool sendIfUnverified = true}) async {
    await currentUser?.reload();
    final user = currentUser;
    if (user == null) throw StateError('Silakan login kembali.');
    if (user.emailVerified) {
      await user.getIdToken(true);
      return;
    }
    if (sendIfUnverified) await user.sendEmailVerification();
    throw StateError(
      'Email belum terverifikasi. Buka tautan verifikasi Firebase di email, lalu coba lagi.',
    );
  }

  /// Mengirim email reset kata sandi melalui Firebase Authentication.
  static Future<void> sendPasswordResetEmail(String email) async {
    if (!isReady) return;
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
  }

  /// Mengubah kata sandi pengguna aktif di Firebase Authentication.
  static Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Silakan login dengan Email/Password terlebih dahulu.',
      );
    }
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  /// Menerjemahkan kode error FirebaseAuth menjadi pesan Bahasa Indonesia yang jelas.
  static String mapAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'user-disabled':
          return 'Akun ini telah dinonaktifkan.';
        case 'user-not-found':
        case 'invalid-credential':
          return 'Email atau kata sandi salah.';
        case 'wrong-password':
          return 'Kata sandi yang dimasukkan salah.';
        case 'email-already-in-use':
          return 'Email sudah terdaftar. Silakan langsung Login.';
        case 'weak-password':
          return 'Kata sandi terlalu lemah (minimal 6 karakter).';
        case 'network-request-failed':
          return 'Koneksi internet bermasalah. Periksa jaringan kamu.';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
        default:
          return error.message ?? 'Autentikasi gagal (${error.code}).';
      }
    }
    if (error is GoogleSignInException) {
      return 'Login Google gagal: ${error.description ?? error.code.name}';
    }
    if (error is TimeoutException) {
      return 'Koneksi ke server melebihi batas waktu. Pastikan server backend dan internet aktif, lalu coba lagi.';
    }
    return 'Terjadi kesalahan: $error';
  }
}
