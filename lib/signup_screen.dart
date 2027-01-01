import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/firebase_service.dart';
import 'core/wallet_service.dart';
import 'login_screen.dart';
import 'pin_screen.dart';
import 'signup_verify_otp_screen.dart';

/// Kumpulan fungsi validasi dan normalisasi otomatis untuk form Sign Up.
class SignUpValidator {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Menormalisasi awalan nomor HP Indonesia (+62 / 62 -> 0) dan menghapus spasi/tanda hubung.
  static String normalizePhone(String raw) {
    var cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)]'), '').trim();
    if (cleaned.startsWith('+62')) {
      cleaned = '0${cleaned.substring(3)}';
    } else if (cleaned.startsWith('62') && cleaned.length >= 10) {
      cleaned = '0${cleaned.substring(2)}';
    }
    return cleaned;
  }

  static String? validatePhone(String raw) {
    final normalized = normalizePhone(raw);
    if (normalized.isEmpty) {
      return 'Nomor HP wajib diisi';
    }
    return WalletService.validateProviderPhone(normalized);
  }

  static String? validateEmail(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Alamat email wajib diisi';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid (contoh: nama@email.com)';
    }
    return null;
  }

  static int calculateAge(DateTime birthDate, {DateTime? now}) {
    final today = now ?? DateTime.now();
    var age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  static String? validateBirthDate(DateTime? birthDate, {DateTime? now}) {
    if (birthDate == null) {
      return 'Tanggal lahir wajib dipilih';
    }
    final today = now ?? DateTime.now();
    final birthDayOnly = DateTime(birthDate.year, birthDate.month, birthDate.day);
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (birthDayOnly.isAfter(todayOnly)) {
      return 'Tanggal lahir tidak boleh di masa depan';
    }
    if (calculateAge(birthDate, now: today) < 17) {
      return 'Usia minimal pendaftaran adalah 17 tahun';
    }
    return null;
  }

  static String? validatePassword(String password) {
    if (password.isEmpty) {
      return 'Password wajib diisi';
    }
    if (password.length < 8) {
      return 'Password minimal 8 karakter';
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    if (!hasLetter || !hasDigit) {
      return 'Password harus mengandung kombinasi huruf dan angka';
    }
    return null;
  }

  static String passwordStrengthLabel(String password) {
    if (password.isEmpty) return '';
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasLower = RegExp(r'[a-z]').hasMatch(password);
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecial = RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(password);

    var score = 0;
    if (password.length >= 8) score++;
    if (hasUpper && hasLower) score++;
    if (hasDigit) score++;
    if (hasSpecial || password.length >= 12) score++;

    if (score <= 1) return 'Lemah';
    if (score <= 2) return 'Sedang';
    return 'Kuat';
  }

  static String? validateConfirmPassword(String password, String confirm) {
    if (confirm.isEmpty) {
      return 'Konfirmasi password wajib diisi';
    }
    if (confirm != password) {
      return 'Password konfirmasi tidak cocok';
    }
    return null;
  }
}

typedef SignupOtpCheckFn = Future<
    ({
      bool ok,
      String message,
      bool alreadyRegistered,
      bool emailRegistered,
      bool phoneRegistered,
    })> Function(String email, {String? phone});

typedef GoogleSignInLookupFn = Future<({String email, String? phone})?> Function();

class SignUpScreen extends StatefulWidget {
  final WidgetBuilder? nextScreenBuilder;
  final SignupOtpCheckFn? checkSignupOtp;
  final GoogleSignInLookupFn? googleSignIn;
  final Future<void> Function()? signOutGoogle;

  const SignUpScreen({
    super.key,
    this.nextScreenBuilder,
    this.checkSignupOtp,
    this.googleSignIn,
    this.signOutGoogle,
  });

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _rePasswordController = TextEditingController();

  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _rePasswordFocus = FocusNode();

  DateTime? _selectedDate;
  bool _isPasswordHidden = true;
  bool _isRePasswordHidden = true;
  bool _submitted = false;
  bool _isSubmitting = false;

  bool _phoneTouched = false;
  bool _emailTouched = false;
  bool _dateTouched = false;
  bool _passwordTouched = false;
  bool _rePasswordTouched = false;

  // Warna Presisi Sesuai Desain Figma Sign Up
  static const Color _inputBgColor = Color(0xFFEFE8F8);
  static const Color _strokeColor = Color(0xFF9867C5);
  static const Color _textPurple = Color(0xFF6B3FA0);
  static const Color _hintPurple = Color(0xFF9867C5);
  static const Color _iconColor = Color(0xFF1E1E1E);
  static const Color _btnDaftarColor = Color(0xFF9867C5);
  static const Color _errorColor = Color(0xFFD32F2F);
  static const Color _validColor = Color(0xFF2E7D32);

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _rePasswordController.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _rePasswordFocus.dispose();
    super.dispose();
  }

  String? get _phoneError =>
      (_phoneTouched || _submitted) ? SignUpValidator.validatePhone(_phoneController.text) : null;

  String? get _emailError =>
      (_emailTouched || _submitted) ? SignUpValidator.validateEmail(_emailController.text) : null;

  String? get _dateError =>
      (_dateTouched || _submitted) ? SignUpValidator.validateBirthDate(_selectedDate) : null;

  String? get _passwordError =>
      (_passwordTouched || _submitted) ? SignUpValidator.validatePassword(_passwordController.text) : null;

  String? get _rePasswordError => (_rePasswordTouched || _submitted)
      ? SignUpValidator.validateConfirmPassword(
          _passwordController.text,
          _rePasswordController.text,
        )
      : null;

  Future<void> _selectDate(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final DateTime initialDate = _selectedDate ?? DateTime(2002, 1, 1);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1945),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _strokeColor,
              onPrimary: Colors.white,
              onSurface: _textPurple,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: _strokeColor,
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted) return;
    setState(() {
      _dateTouched = true;
      if (picked != null) {
        _selectedDate = picked;
      }
    });
  }

  Future<void> _onSignUpSubmit() async {
    if (_isSubmitting) return;

    setState(() {
      _submitted = true;
    });

    final phoneErr = SignUpValidator.validatePhone(_phoneController.text);
    final emailErr = SignUpValidator.validateEmail(_emailController.text);
    final dateErr = SignUpValidator.validateBirthDate(_selectedDate);
    final passErr = SignUpValidator.validatePassword(_passwordController.text);
    final rePassErr = SignUpValidator.validateConfirmPassword(
      _passwordController.text,
      _rePasswordController.text,
    );

    final firstError = phoneErr ?? emailErr ?? dateErr ?? passErr ?? rePassErr;
    if (firstError != null) {
      _showSnackBar(firstError, isError: true);
      if (phoneErr != null) {
        _phoneFocus.requestFocus();
        SystemChannels.textInput.invokeMethod('TextInput.show');
      } else if (emailErr != null) {
        _emailFocus.requestFocus();
        SystemChannels.textInput.invokeMethod('TextInput.show');
      } else if (dateErr != null) {
        FocusScope.of(context).unfocus();
      } else if (passErr != null) {
        _passwordFocus.requestFocus();
        SystemChannels.textInput.invokeMethod('TextInput.show');
      } else if (rePassErr != null) {
        _rePasswordFocus.requestFocus();
        SystemChannels.textInput.invokeMethod('TextInput.show');
      }
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _isSubmitting = true);

    final phone = SignUpValidator.normalizePhone(_phoneController.text);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final birthDate = _selectedDate!;
    String? createdUid;

    try {
      if (widget.nextScreenBuilder == null || widget.checkSignupOtp != null) {
        final otpChecker = widget.checkSignupOtp ?? ApiService.sendSignupOtp;
        final otpRes = await otpChecker(email, phone: phone);
        if (!mounted) return;
        if (!otpRes.ok) {
          if (otpRes.alreadyRegistered) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => LoginScreen(
                  initialEmail: otpRes.emailRegistered ? email : null,
                  initialNotice: otpRes.message,
                ),
              ),
            );
            return;
          }
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(otpRes.message),
                backgroundColor: const Color(0xFFC62828),
              ),
            );
          return;
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(otpRes.message),
              backgroundColor: const Color(0xFF28A745),
            ),
          );
      }

      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: widget.nextScreenBuilder ??
              (_) => SignupVerifyOtpScreen(
                email: email,
                useEmailOtp: true,
                onComplete: (pin, name, address) async {
                  if (createdUid == null) {
                    ApiService.authToken = null;
                    final credential =
                        await FirebaseService.registerOrClaimVerifiedEmail(
                      email: email,
                      password: password,
                      syncOrphanPassword: ApiService.syncSignupOrphanFirebase,
                    );
                    createdUid = credential.user?.uid;
                    if (createdUid == null) {
                      throw StateError('Akun Firebase belum bisa dibuat.');
                    }
                  }
                  final user = FirebaseService.currentUser;
                  if (user == null || user.uid != createdUid) {
                    throw StateError('Silakan masuk untuk melanjutkan aktivasi akun.');
                  }
                  final status = await ApiService.syncFirebaseSession(
                    pin: pin,
                    name: name,
                    address: address,
                    phone: phone,
                    birthDate: birthDate,
                    authProvider: 'email',
                  );
                  if (status != 'success') {
                    throw StateError('Pendaftaran belum bisa diselesaikan.');
                  }
                },
              ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _onGoogleSignUp() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final signOutFn = widget.signOutGoogle ?? FirebaseService.signOut;
    try {
      final ({String email, String? phone})? googleAccount;
      if (widget.googleSignIn != null) {
        googleAccount = await widget.googleSignIn!();
      } else {
        final credential = await FirebaseService.signInWithGoogle();
        final user = credential?.user;
        googleAccount = user == null
            ? null
            : (email: (user.email ?? '').trim(), phone: user.phoneNumber?.trim());
      }
      if (googleAccount == null || !mounted) return;

      final email = googleAccount.email.trim();
      if (email.isEmpty) {
        await signOutFn();
        if (!mounted) return;
        _showSnackBar('Email akun Google tidak ditemukan.', isError: true);
        return;
      }

      String? candidatePhone;
      final typedPhone = SignUpValidator.normalizePhone(_phoneController.text);
      if (typedPhone.isNotEmpty &&
          SignUpValidator.validatePhone(typedPhone) == null) {
        candidatePhone = typedPhone;
      } else {
        final gPhone = googleAccount.phone?.trim() ?? '';
        if (gPhone.isNotEmpty) {
          final normalizedGPhone = SignUpValidator.normalizePhone(gPhone);
          if (SignUpValidator.validatePhone(normalizedGPhone) == null) {
            candidatePhone = normalizedGPhone;
          }
        }
      }

      final otpChecker = widget.checkSignupOtp ?? ApiService.sendSignupOtp;
      final otpRes = await otpChecker(email, phone: candidatePhone);
      if (!mounted) return;

      if (!otpRes.ok) {
        await signOutFn();
        if (!mounted) return;
        if (otpRes.alreadyRegistered) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => LoginScreen(
                initialEmail: email,
                initialNotice: 'Akun Anda telah terdaftar, silakan Log In.',
              ),
            ),
          );
          return;
        }
        _showSnackBar(otpRes.message, isError: true);
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(otpRes.message),
            backgroundColor: const Color(0xFF28A745),
          ),
        );

      String? collectedPhone = candidatePhone;
      if ((collectedPhone == null || collectedPhone.isEmpty) &&
          widget.nextScreenBuilder == null) {
        collectedPhone = await promptPhoneForGoogleUser(
          context,
          confirmLabel: 'Simpan & Verifikasi OTP',
        );
        if (!mounted) return;
        if (collectedPhone == null || collectedPhone.trim().isEmpty) {
          await signOutFn();
          return;
        }
      }

      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: widget.nextScreenBuilder ??
              (_) => SignupVerifyOtpScreen(
                email: email,
                useEmailOtp: true,
                onComplete: (pin, name, address) async {
                  final user = FirebaseService.currentUser;
                  if (user == null) {
                    throw StateError(
                      'Sesi Google belum aktif. Silakan ulangi daftar dengan Google.',
                    );
                  }
                  ApiService.authToken = null;
                  final status = await ApiService.syncFirebaseSession(
                    pin: pin,
                    name: name,
                    address: address,
                    phone: collectedPhone,
                    authProvider: 'google',
                  );
                  if (status != 'success') {
                    throw StateError(
                      'Pendaftaran dengan Google belum bisa diselesaikan.',
                    );
                  }
                },
              ),
        ),
      );
    } catch (e) {
      await signOutFn();
      if (!mounted) return;
      _showSnackBar(
        e is StateError ? e.message.toString() : FirebaseService.mapAuthError(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.poppins(fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? const Color(0xFFC62828) : _btnDaftarColor,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Color _resolveBorderColor({required String? error, required bool isValid}) {
    if (error != null) return _errorColor;
    if (isValid) return _validColor;
    return _strokeColor;
  }

  @override
  Widget build(BuildContext context) {
    final bool phoneValid =
        _phoneController.text.isNotEmpty && SignUpValidator.validatePhone(_phoneController.text) == null;
    final bool emailValid =
        _emailController.text.isNotEmpty && SignUpValidator.validateEmail(_emailController.text) == null;
    final bool dateValid =
        _selectedDate != null && SignUpValidator.validateBirthDate(_selectedDate) == null;
    final bool passValid =
        _passwordController.text.isNotEmpty && SignUpValidator.validatePassword(_passwordController.text) == null;
    final bool rePassValid = _rePasswordController.text.isNotEmpty &&
        SignUpValidator.validateConfirmPassword(
              _passwordController.text,
              _rePasswordController.text,
            ) ==
            null;

    final String passwordStrength = SignUpValidator.passwordStrengthLabel(_passwordController.text);

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Lengkungan ungu kiri bawah (fixed di dasar layar)
          Positioned(
            bottom: 0,
            left: 0,
            width: 254,
            height: 131,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/figma_bottom_curve.png',
                fit: BoxFit.fill,
              ),
            ),
          ),

          SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // 1. Kubah Ungu Atas dengan Logo Xema
                        SizedBox(
                          width: double.infinity,
                          height: 203,
                          child: Image.asset(
                            'assets/images/figma_top_dome.png',
                            fit: BoxFit.fill,
                            alignment: Alignment.topCenter,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Kontainer utama lebar konsisten 326 sesuai kanvas Figma
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 326),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 2. Judul: "Sign up"
                                Padding(
                                  padding: const EdgeInsets.only(left: 10),
                                  child: Text(
                                    'Sign up',
                                    style: GoogleFonts.pochaevsk(
                                      fontSize: 32,
                                      fontWeight: FontWeight.normal,
                                      color: _textPurple,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // 3. Phone number
                                _buildTextFormField(
                                  icon: Icons.phone_outlined,
                                  hint: 'Phone number',
                                  controller: _phoneController,
                                  focusNode: _phoneFocus,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                                    LengthLimitingTextInputFormatter(15),
                                  ],
                                  borderColor: _resolveBorderColor(
                                    error: _phoneError,
                                    isValid: phoneValid,
                                  ),
                                  errorText: _phoneError,
                                  showValidCheck: phoneValid,
                                  onChanged: (_) => setState(() => _phoneTouched = true),
                                  onSubmitted: (_) => _emailFocus.requestFocus(),
                                ),

                                const SizedBox(height: 18),

                                // 4. Email address
                                _buildTextFormField(
                                  icon: Icons.mail_outline_rounded,
                                  hint: 'Email address',
                                  controller: _emailController,
                                  focusNode: _emailFocus,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  borderColor: _resolveBorderColor(
                                    error: _emailError,
                                    isValid: emailValid,
                                  ),
                                  errorText: _emailError,
                                  showValidCheck: emailValid,
                                  onChanged: (_) => setState(() => _emailTouched = true),
                                  onSubmitted: (_) => _selectDate(context),
                                ),

                                const SizedBox(height: 18),

                                // 5. Tanggal Lahir
                                _buildDatePickerField(
                                  context,
                                  borderColor: _resolveBorderColor(
                                    error: _dateError,
                                    isValid: dateValid,
                                  ),
                                  errorText: _dateError,
                                ),

                                const SizedBox(height: 18),

                                // 6. Password
                                _buildTextFormField(
                                  icon: Icons.lock_outline_rounded,
                                  hint: 'Password',
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  isPassword: true,
                                  isObscured: _isPasswordHidden,
                                  textInputAction: TextInputAction.next,
                                  borderColor: _resolveBorderColor(
                                    error: _passwordError,
                                    isValid: passValid,
                                  ),
                                  errorText: _passwordError,
                                  helperText: (_passwordError == null &&
                                          _passwordController.text.isNotEmpty)
                                      ? 'Kekuatan sandi: $passwordStrength'
                                      : null,
                                  helperColor: passwordStrength == 'Kuat'
                                      ? _validColor
                                      : (passwordStrength == 'Sedang'
                                          ? const Color(0xFF7E51B3)
                                          : const Color(0xFFE65100)),
                                  onToggleObscure: () {
                                    setState(() {
                                      _isPasswordHidden = !_isPasswordHidden;
                                    });
                                  },
                                  onChanged: (_) => setState(() => _passwordTouched = true),
                                  onSubmitted: (_) => _rePasswordFocus.requestFocus(),
                                ),

                                const SizedBox(height: 18),

                                // 7. Re enter password
                                _buildTextFormField(
                                  icon: Icons.lock_outline_rounded,
                                  hint: 'Re enter password',
                                  controller: _rePasswordController,
                                  focusNode: _rePasswordFocus,
                                  isPassword: true,
                                  isObscured: _isRePasswordHidden,
                                  textInputAction: TextInputAction.done,
                                  borderColor: _resolveBorderColor(
                                    error: _rePasswordError,
                                    isValid: rePassValid,
                                  ),
                                  errorText: _rePasswordError,
                                  helperText: (_rePasswordError == null && rePassValid)
                                      ? 'Password cocok'
                                      : null,
                                  helperColor: _validColor,
                                  onToggleObscure: () {
                                    setState(() {
                                      _isRePasswordHidden = !_isRePasswordHidden;
                                    });
                                  },
                                  onChanged: (_) => setState(() => _rePasswordTouched = true),
                                  onSubmitted: (_) => _onSignUpSubmit(),
                                ),

                                const SizedBox(height: 28),

                                // 8. Tombol Daftar Sekarang
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _isSubmitting ? null : _onSignUpSubmit,
                                      borderRadius: BorderRadius.circular(26),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          color: _btnDaftarColor,
                                          borderRadius: BorderRadius.circular(26),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF7E51B3)
                                                  .withValues(alpha: 0.35),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: _isSubmitting
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    valueColor:
                                                        AlwaysStoppedAnimation<Color>(
                                                      Colors.white,
                                                    ),
                                                  ),
                                                )
                                              : Text(
                                                  'Daftar Sekarang',
                                                  style: GoogleFonts.robotoSlab(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                    letterSpacing: 0.3,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // 8B. Tombol Daftar dengan Google
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _isSubmitting ? null : _onGoogleSignUp,
                                      borderRadius: BorderRadius.circular(24),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(24),
                                          border: Border.all(
                                            color: _strokeColor,
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Image.asset(
                                              'assets/icons/google_g.png',
                                              width: 18,
                                              height: 18,
                                              excludeFromSemantics: true,
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              'Daftar dengan Google',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: _textPurple,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 22),

                                // 9. Footer: "Already have an account? Log in"
                                Center(
                                  child: Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'Already have an account? ',
                                        style: GoogleFonts.pochaevsk(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF1E1E1E),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => const LoginScreen(),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          'Log in',
                                          style: GoogleFonts.pochaevsk(
                                            fontSize: 15,
                                            color: _strokeColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 36),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextFormField({
    required IconData icon,
    required String hint,
    required TextEditingController controller,
    required FocusNode focusNode,
    required Color borderColor,
    required ValueChanged<String> onChanged,
    ValueChanged<String>? onSubmitted,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    List<TextInputFormatter>? inputFormatters,
    bool isPassword = false,
    bool isObscured = false,
    VoidCallback? onToggleObscure,
    String? errorText,
    String? helperText,
    Color? helperColor,
    bool showValidCheck = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            focusNode.requestFocus();
            SystemChannels.textInput.invokeMethod('TextInput.show');
          },
          child: Container(
            width: double.infinity,
            height: 55,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: _inputBgColor,
              borderRadius: BorderRadius.circular(27.5),
              border: Border.all(
                color: borderColor,
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7E51B3).withValues(alpha: 0.35),
                  blurRadius: 8,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: _iconColor,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    keyboardType: keyboardType,
                    textInputAction: textInputAction,
                    inputFormatters: inputFormatters,
                    obscureText: isPassword && isObscured,
                    stylusHandwritingEnabled: false,
                    onTap: () {
                      SystemChannels.textInput.invokeMethod('TextInput.show');
                    },
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    style: GoogleFonts.rasa(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: _textPurple,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: GoogleFonts.rasa(
                        fontSize: 20,
                        fontWeight: FontWeight.normal,
                        color: _hintPurple,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (showValidCheck && !isPassword)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: _validColor,
                  ),
                if (isPassword && controller.text.isNotEmpty)
                  GestureDetector(
                    onTap: onToggleObscure,
                    child: Icon(
                      isObscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: _iconColor,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(
              errorText,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: _errorColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ] else if (helperText != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(
              helperText,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: helperColor ?? _textPurple,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDatePickerField(
    BuildContext context, {
    required Color borderColor,
    required String? errorText,
  }) {
    final String dateDisplay = _selectedDate == null
        ? 'Tanggal Lahir'
        : '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => _selectDate(context),
          child: Container(
            width: double.infinity,
            height: 55,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: _inputBgColor,
              borderRadius: BorderRadius.circular(27.5),
              border: Border.all(
                color: borderColor,
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7E51B3).withValues(alpha: 0.35),
                  blurRadius: 8,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: _iconColor,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    dateDisplay,
                    style: GoogleFonts.rasa(
                      fontSize: 20,
                      fontWeight:
                          _selectedDate == null ? FontWeight.normal : FontWeight.w600,
                      color: _selectedDate == null ? _hintPurple : _textPurple,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _strokeColor,
                  size: 26,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Text(
              errorText,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: _errorColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
