import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xema_app/signup_screen.dart';
import 'package:xema_app/signup_verify_otp_screen.dart';
import 'package:xema_app/profile_screen.dart';
import 'package:xema_app/pin_screen.dart';
import 'package:xema_app/login_screen.dart';
import 'package:xema_app/forget_password_screen.dart';
import 'package:xema_app/verify_otp_screen.dart';
import 'package:xema_app/core/api_service.dart';

void main() {
  group('SignUpValidator unit tests', () {
    test('normalizes Indonesian phone prefixes and validates digits', () {
      expect(
          SignUpValidator.normalizePhone('+62 812-3456-7890'), '081234567890');
      expect(SignUpValidator.normalizePhone('628123456789'), '08123456789');
      expect(SignUpValidator.validatePhone('081234567890'), isNull);
      expect(SignUpValidator.validatePhone('+6281234567890'), isNull);
      expect(SignUpValidator.validatePhone(''), 'Nomor HP wajib diisi');
      expect(SignUpValidator.validatePhone('12345'), isNotNull);
    });

    test('validates email format', () {
      expect(SignUpValidator.validateEmail('user@example.com'), isNull);
      expect(SignUpValidator.validateEmail(''), 'Alamat email wajib diisi');
      expect(SignUpValidator.validateEmail('salah-format'), isNotNull);
    });

    test('validates birth date and minimum age 17', () {
      final now = DateTime(2026, 12, 2);
      expect(SignUpValidator.validateBirthDate(null, now: now), isNotNull);
      expect(
        SignUpValidator.validateBirthDate(DateTime(2027, 1, 1), now: now),
        'Tanggal lahir tidak boleh di masa depan',
      );
      expect(
        SignUpValidator.validateBirthDate(DateTime(2012, 5, 10), now: now),
        'Usia minimal pendaftaran adalah 17 tahun',
      );
      expect(
        SignUpValidator.validateBirthDate(DateTime(2005, 1, 1), now: now),
        isNull,
      );
    });

    test('validates password strength and confirmation match', () {
      expect(SignUpValidator.validatePassword('1234567'),
          'Password minimal 8 karakter');
      expect(
        SignUpValidator.validatePassword('abcdefgh'),
        'Password harus mengandung kombinasi huruf dan angka',
      );
      expect(SignUpValidator.validatePassword('Xema1234'), isNull);
      expect(SignUpValidator.passwordStrengthLabel('Xema1234!'), 'Kuat');
      expect(
        SignUpValidator.validateConfirmPassword('Xema1234', 'Xema0000'),
        'Password konfirmasi tidak cocok',
      );
      expect(
        SignUpValidator.validateConfirmPassword('Xema1234', 'Xema1234'),
        isNull,
      );
    });
  });

  group('SignUpScreen widget tests', () {
    testWidgets('renders 5 Figma fields without old UTS extra fields',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SignUpScreen(
            nextScreenBuilder: (_) => const Scaffold(
              body: Center(child: Text('OTP Verification Route')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign up'), findsOneWidget);
      expect(find.text('Phone number'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      expect(find.text('Tanggal Lahir'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Re enter password'), findsOneWidget);
      expect(find.text('Daftar Sekarang'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);

      // Pastikan field lama UTS sudah tidak ada sesuai desain Figma baru
      expect(find.text('Tempat Lahir'), findsNothing);
      expect(find.text('KTP'), findsNothing);
      expect(find.text('Pasport'), findsNothing);
      expect(find.text('Upload Pas Foto Wajah'), findsNothing);
    });

    testWidgets(
        'shows validation errors on empty submit and navigates when valid',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: SignUpScreen(
            nextScreenBuilder: (_) => const Scaffold(
              body: Center(child: Text('OTP Verification Route')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Submit saat kosong -> muncul semua pesan validasi
      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();

      expect(find.text('Nomor HP wajib diisi'), findsWidgets);
      expect(find.text('Alamat email wajib diisi'), findsOneWidget);
      expect(find.text('Tanggal lahir wajib dipilih'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);
      expect(find.text('Konfirmasi password wajib diisi'), findsOneWidget);

      // 2. Isi semua form dengan benar
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '+6281234567890');
      await tester.enterText(textFields.at(1), 'siska@xema.id');
      await tester.enterText(textFields.at(2), 'Xema2026');
      await tester.enterText(textFields.at(3), 'Xema2026');
      await tester.pumpAndSettle();

      // Pilih Tanggal Lahir (default initialDate 2002-01-01 -> umur > 17)
      await tester.tap(find.text('Tanggal Lahir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('01/01/2002'), findsOneWidget);
      expect(find.text('Password cocok'), findsOneWidget);

      // 3. Submit valid -> otomatis navigasi ke SignupVerifyOtpScreen
      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();

      expect(ApiService.authToken, isNull);
      expect(find.text('OTP Verification Route'), findsOneWidget);
    });

    testWidgets('wrong demo OTP does not advance to profile', (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        home: SignupVerifyOtpScreen(
          email: 'draft@example.com',
          onComplete: (_, __, ___) async =>
              fail('OTP must not activate an account'),
        ),
      ));
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Kode demo salah. Coba lagi.'), findsOneWidget);
      expect(find.byType(ProfileScreen), findsNothing);

      for (final key in [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
        LogicalKeyboardKey.digit5,
        LogicalKeyboardKey.digit6,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(ApiService.authToken, isNull);
    });

    testWidgets(
        'account completion requires matching PIN and explicit continue',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final submitted = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: PinScreen(onComplete: (pin) async => submitted.add(pin)),
      ));
      await tester.pumpAndSettle();

      Future<void> enter(LogicalKeyboardKey digit) async {
        for (var i = 0; i < 6; i++) {
          await tester.sendKeyEvent(digit);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }

      await enter(LogicalKeyboardKey.digit1);
      expect(submitted, isEmpty);
      await enter(LogicalKeyboardKey.digit2);
      expect(submitted, isEmpty);
      expect(find.text('Kedua PIN berbeda. Buat kembali PIN kamu.'),
          findsOneWidget);
      await enter(LogicalKeyboardKey.digit3);
      await enter(LogicalKeyboardKey.digit3);
      expect(submitted, ['333333']);
      expect(find.text('Ke Beranda'), findsOneWidget);
    });

    testWidgets(
        'duplicate email or phone redirects to LoginScreen with notification',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? capturedPhone;
      await tester.pumpWidget(
        MaterialApp(
          home: SignUpScreen(
            checkSignupOtp: (email, {phone}) async {
              capturedPhone = phone;
              return (
                ok: false,
                message:
                    'Email dan nomor HP Anda sudah terdaftar. Tidak bisa mendaftar 2 kali, silakan masuk di halaman Login.',
                alreadyRegistered: true,
                emailRegistered: true,
                phoneRegistered: true,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '085178026366');
      await tester.enterText(textFields.at(1), 'dwisiska577@gmail.com');
      await tester.enterText(textFields.at(2), 'Xema2026');
      await tester.enterText(textFields.at(3), 'Xema2026');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tanggal Lahir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();

      expect(capturedPhone, '085178026366');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(
        find.textContaining('sudah terdaftar'),
        findsOneWidget,
      );
      expect(find.text('dwisiska577@gmail.com'), findsOneWidget);
    });

    testWidgets(
        'ForgetPasswordScreen and VerifyOtpScreen clearly explain email OTP',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ForgetPasswordScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('dikirim ke email'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: VerifyOtpScreen(
            email: 'dwisiska577@gmail.com',
            maskedEmail: 'dw***@gmail.com',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('dw***@gmail.com'), findsOneWidget);
    });

    testWidgets(
        'Google Sign-Up rejects already-registered email and redirects to LoginScreen',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var signedOut = false;
      String? checkedEmail;

      await tester.pumpWidget(
        MaterialApp(
          home: SignUpScreen(
            googleSignIn: () async => (
              email: 'annisaliandes@gmail.com',
              phone: null,
            ),
            signOutGoogle: () async {
              signedOut = true;
            },
            checkSignupOtp: (email, {phone}) async {
              checkedEmail = email;
              return (
                ok: false,
                message: 'Akun sudah terdaftar',
                alreadyRegistered: true,
                emailRegistered: true,
                phoneRegistered: false,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar dengan Google'));
      await tester.pumpAndSettle();

      expect(checkedEmail, 'annisaliandes@gmail.com');
      expect(signedOut, isTrue);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Akun Anda telah terdaftar, silakan Log In.'),
        findsOneWidget,
      );
      expect(find.text('annisaliandes@gmail.com'), findsOneWidget);
    });

    testWidgets(
        'Google Sign-Up requires email OTP verification for unregistered account',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: SignUpScreen(
            googleSignIn: () async => (
              email: 'baru.google@gmail.com',
              phone: '085178026366',
            ),
            signOutGoogle: () async {},
            checkSignupOtp: (email, {phone}) async => (
              ok: true,
              message: 'Kode OTP 6 digit telah dikirim ke baru.google@gmail.com.',
              alreadyRegistered: false,
              emailRegistered: false,
              phoneRegistered: false,
            ),
            nextScreenBuilder: (_) => const Scaffold(
              key: Key('google-otp-next'),
              body: Center(child: Text('Verifikasi OTP Google')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar dengan Google'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('google-otp-next')), findsOneWidget);
      expect(find.text('Verifikasi OTP Google'), findsOneWidget);
    });

    testWidgets(
        'ProfileScreen anchors bottom decorative curve flush to the bottom edge',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(
            email: 'anisaliandes@gmail.com',
            onComplete: (_, __, ___) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final botCurveFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/figma_personal_bot_curve_clean.png',
      );
      expect(botCurveFinder, findsOneWidget);
      final bottomRight = tester.getBottomRight(botCurveFinder);
      expect(bottomRight.dy, 852.0);
      expect(bottomRight.dx, 393.0);
    });

    testWidgets(
        'SignupVerifyOtpScreen keeps bottom keypad row above system navigation bar',
        (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(bottom: 48);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);

      await tester.pumpWidget(
        MaterialApp(
          home: SignupVerifyOtpScreen(
            email: 'anisaliandes@gmail.com',
            useEmailOtp: true,
            onComplete: (_, __, ___) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final zeroBottom = tester.getBottomLeft(find.text('0')).dy;
      expect(zeroBottom, lessThanOrEqualTo(804.0));
    });
  });
}
