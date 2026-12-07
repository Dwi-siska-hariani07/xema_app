import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/firebase_service.dart';
import 'core/wallet_service.dart';
import 'pin_screen.dart';
import 'signup_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _gmailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  bool _showSuccessPopup = false;

  final Color figmaPurple = const Color(0xFFE498FF);
  final Color titlePurple = const Color(0xFF1C0823);
  final Color descPurple = const Color(0xFF1E1E1E);
  final Color inputBorderColor = const Color(0xFFD9D9D9);
  final Color iconPurple = const Color(0xFF772096);
  final Color saveBtnActive = const Color(0xFF9024B5);
  final Color saveBtnDisabled = const Color(0xFFD185EC);

  @override
  void initState() {
    super.initState();
    // Isi otomatis Gmail dari pendaftaran / Firebase Auth agar konsisten
    final registeredEmail = RegisteredAccountStore.latestAccount?.email ?? '';
    final firebaseEmail = FirebaseService.currentUser?.email ?? '';
    final activeEmail = WalletService.userEmail.isNotEmpty
        ? WalletService.userEmail
        : (registeredEmail.isNotEmpty ? registeredEmail : firebaseEmail);
    if (activeEmail.isNotEmpty) {
      _gmailController.text = activeEmail;
    }

    final currentName = WalletService.userName;
    if (currentName.isNotEmpty && currentName != 'LISA ARUNIA') {
      _nameController.text = currentName;
    } else if ((FirebaseService.currentUser?.displayName ?? '').isNotEmpty) {
      _nameController.text = FirebaseService.currentUser!.displayName!;
    }

    if (WalletService.userAddress.isNotEmpty) {
      _addressController.text = WalletService.userAddress;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _gmailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _onSavePressed() {
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final email = _gmailController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      _showError('Nama lengkap wajib diisi.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      _showError('Masukkan alamat email yang valid.');
      return;
    }
    if (address.isEmpty) {
      _showError('Alamat wajib diisi.');
      return;
    }

    WalletService.setUserProfile(
      name: name,
      email: email,
      address: address,
    );

    final fbUser = FirebaseService.currentUser;
    if (fbUser != null) {
      unawaited(
        ApiService.syncFirebaseUser(
          firebaseUid: fbUser.uid,
          email: email,
          name: name,
          phone: WalletService.userPhone,
          authProvider: 'email',
        ),
      );
    }

    setState(() {
      _showSuccessPopup = true;
    });
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: const Color(0xFFC62828),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onClosePopup() {
    setState(() {
      _showSuccessPopup = false;
    });
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PinScreen(),
      ),
    );
  }

  Widget _buildInputCard({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required Color iconColor,
    required TextInputType keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
  }) {
    return Container(
      height: 58,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: inputBorderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        style: GoogleFonts.poppins(
          fontSize: 16,
          color: const Color(0xFF1E1E1E),
        ),
        decoration: InputDecoration(
          icon: Icon(icon, size: 24, color: iconColor),
          hintText: hintText,
          hintStyle: GoogleFonts.rasa(
            fontSize: 18,
            color: const Color(0xFF757575),
          ),
          border: InputBorder.none,
          isDense: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned(
            top: -85,
            left: -85,
            width: 330,
            height: 240,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(
                  Radius.elliptical(330 / 2, 240 / 2),
                ),
                color: figmaPurple,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            width: 336,
            height: 157,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/figma_personal_bot_curve_clean.png',
                fit: BoxFit.fill,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          color: Colors.transparent,
                          alignment: Alignment.centerLeft,
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 22,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Personal Details',
                        style: GoogleFonts.pochaevsk(
                          fontSize: 30,
                          color: titlePurple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'Your personal information will help our service to reach you easily',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rasa(
                        fontSize: 17.5,
                        height: 1.25,
                        color: descPurple,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Image.asset(
                    'assets/images/figma_personal_avatar.png',
                    width: 105,
                    height: 105,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 28),
                  _buildInputCard(
                    controller: _nameController,
                    hintText: 'Full name',
                    icon: Icons.person_outline_rounded,
                    iconColor: iconPurple.withValues(alpha: 0.75),
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 18),
                  _buildInputCard(
                    controller: _gmailController,
                    hintText: 'Gmail',
                    icon: Icons.mail_rounded,
                    iconColor: const Color(0xFF1E1E1E),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 18),
                  _buildInputCard(
                    controller: _addressController,
                    hintText: 'Address',
                    icon: Icons.location_on_outlined,
                    iconColor: const Color(0xFF1E1E1E),
                    keyboardType: TextInputType.streetAddress,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _onSavePressed(),
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: _onSavePressed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _showSuccessPopup ? saveBtnDisabled : saveBtnActive,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: const BorderSide(
                            color: Color(0xFF1C0823),
                            width: 1.0,
                          ),
                        ),
                      ),
                      child: Text(
                        'Save',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          if (_showSuccessPopup) ...[
            Positioned.fill(
              child: GestureDetector(
                onTap: _onClosePopup,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 265,
                height: 250,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 12,
                      right: 14,
                      child: GestureDetector(
                        onTap: _onClosePopup,
                        child: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Color(0xFF555555),
                        ),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: _onClosePopup,
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFCA31FF),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 48,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Success',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
