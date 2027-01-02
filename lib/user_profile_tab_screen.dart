import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';
import 'security_screen.dart';
import 'help_screen.dart';
import 'core/wallet_service.dart';

/// Screen Profil User (Figma Node-ID: 32:2, 529:170, 529:171, 38:162, 38:167, 38:171, 38:174, 38:177, 38:181)
/// 100% Mengikuti spesifikasi nilai presisi dari SVG & Inspeksi Figma:
/// - Header: Fill #CA31FF, Height: 128 + status bar
/// - Ellipses opacity 0.2 #D9D9D9
/// - Capsule Lisa Arunia: X: 21, Y: 58, W: 219, H: 61, R: 25..30.5, Fill: #8F46A8 opacity 0.5
/// - Rectangle 25 (Card Menu): X: 31, Y: 186, W: 336, H: 427, R: 25, Fill #FFFFFF
///   - Stroke: Inside #CA31FF 100% 1px + #000000 20%
///   - Shadow: Drop shadow rgba(213, 56, 249, 0.52) (#D538F9), blur 5, spread 3, offset (0, 4)
///   - Dividers: Y 289.7, Y 393.9, Y 500.0 (stroke #000000 20%)
///   - Font: Poltawski Nowy, SemiBold (w600), 20, Fill #000000
///   - Icons & Arrow color: #52086B
/// - Log Out Button: X: 37, Y: 666, W: 319, H: 46, R: 23, Fill #FFFFFF
///   - Stroke: Inside #CA31FF 100% 1px + #000000 20%
///   - Shadow: rgba(213, 56, 249, 0.52), blur 5, spread 3, offset (0, 4)
///   - Text: Log Out, Poltawski Nowy SemiBold 18, color #FA2323
class UserProfileTabScreen extends StatelessWidget {
  const UserProfileTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = (screenWidth / 373.0).clamp(0.85, 1.25);
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ===================================================================
            // 1. HEADER SECTION (Responsif untuk semua lebar layar HP)
            // ===================================================================
            Container(
              width: double.infinity,
              color: const Color(0xFF9867C5),
              padding: EdgeInsets.fromLTRB(
                20 * scale,
                (statusBarHeight > 0 ? statusBarHeight + 10 : 34) * 1.0,
                20 * scale,
                16 * scale,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: Image.asset(
                      'assets/images/xema_header_logo_flawless.png',
                      height: 34 * scale,
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(height: 4 * scale),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: screenWidth - (40 * scale),
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12 * scale,
                        vertical: 10 * scale,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7E51B3).withValues(alpha: 0.50),
                        borderRadius: BorderRadius.circular(25 * scale),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 40 * scale,
                            height: 40 * scale,
                            child: ValueListenableBuilder<Uint8List?>(
                              valueListenable:
                                  WalletService.userAvatarBytesNotifier,
                              builder: (context, avatarBytes, _) {
                                if (avatarBytes != null) {
                                  return ClipOval(
                                    child: Image.memory(
                                      avatarBytes,
                                      width: 40 * scale,
                                      height: 40 * scale,
                                      fit: BoxFit.cover,
                                    ),
                                  );
                                }
                                return Image.asset(
                                  'assets/profile/figma_avatar_user.png',
                                  width: 40 * scale,
                                  height: 40 * scale,
                                  fit: BoxFit.contain,
                                );
                              },
                            ),
                          ),
                          SizedBox(width: 12 * scale),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ValueListenableBuilder<String>(
                                  valueListenable: WalletService.userNameNotifier,
                                  builder: (context, userName, _) {
                                    return Text(
                                      userName.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poltawskiNowy(
                                        fontSize: 15 * scale,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 0.5,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 2),
                                ValueListenableBuilder<String>(
                                  valueListenable: WalletService.userPhoneNotifier,
                                  builder: (context, _, __) {
                                    return Text(
                                      WalletService.formattedUserPhone,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 12.5 * scale,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFFEFE8F8),
                                        letterSpacing: 0.3,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 6 * scale),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 26 * scale),

            // ===================================================================
            // 2. KARTU MENU UTAMA (Responsif agar muat rapi di berbagai ukuran layar)
            // ===================================================================
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24 * scale),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: const Color(0xFF9867C5),
                      width: 1.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x859867C5),
                        blurRadius: 5,
                        offset: Offset(0, 4),
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMenuRow(
                        iconAsset: 'assets/profile/icon_user.png',
                        iconWidth: 32,
                        iconHeight: 34,
                        title: 'Profil Saya',
                        isFirst: true,
                        isLast: false,
                        scale: scale,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const EditProfileScreen(),
                            ),
                          );
                        },
                      ),
                      const _FigmaDivider(),
                      _buildMenuRow(
                        iconAsset: 'assets/profile/icon_gear.png',
                        iconWidth: 36,
                        iconHeight: 36,
                        title: 'Pengaturan',
                        isFirst: false,
                        isLast: false,
                        scale: scale,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SettingsScreen(),
                            ),
                          );
                        },
                      ),
                      const _FigmaDivider(),
                      _buildMenuRow(
                        iconAsset: 'assets/profile/icon_shield.png',
                        iconWidth: 34,
                        iconHeight: 32,
                        title: 'Keamanan',
                        isFirst: false,
                        isLast: false,
                        scale: scale,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SecurityScreen(),
                            ),
                          );
                        },
                      ),
                      const _FigmaDivider(),
                      _buildMenuRow(
                        iconAsset: 'assets/profile/icon_help.png',
                        iconWidth: 32,
                        iconHeight: 32,
                        title: 'Bantuan',
                        isFirst: false,
                        isLast: true,
                        scale: scale,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const HelpScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: 24 * scale),

            // ===================================================================
            // 3. TOMBOL LOG OUT
            // ===================================================================
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32 * scale),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                          title: const Text('Keluar dari Akun?'),
                          content: const Text(
                              'Apakah Anda yakin ingin keluar dari akun Xema ini?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Batal'),
                            ),
                            TextButton(
                              onPressed: () async {
                                await WalletService.signOutSession();
                                if (!context.mounted) return;
                                Navigator.pop(context);
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const LoginScreen()),
                                  (route) => false,
                                );
                              },
                              child: const Text('Keluar',
                                  style: TextStyle(color: Color(0xFFFA2323))),
                            ),
                          ],
                        );
                      },
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: const Color(0xFF9867C5),
                        width: 1.0,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x859867C5),
                          blurRadius: 5,
                          offset: Offset(0, 4),
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Log Out',
                      style: GoogleFonts.poltawskiNowy(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFA2323),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            SizedBox(height: 28 * scale),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuRow({
    required String iconAsset,
    required double iconWidth,
    required double iconHeight,
    required String title,
    required bool isFirst,
    required bool isLast,
    required double scale,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(25) : Radius.zero,
        bottom: isLast ? const Radius.circular(25) : Radius.zero,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 24 * scale,
          vertical: 20 * scale,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 40 * scale,
              height: 40 * scale,
              child: Center(
                child: Image.asset(
                  iconAsset,
                  width: iconWidth * scale,
                  height: iconHeight * scale,
                  fit: BoxFit.contain,
                  color: const Color(0xFF6B3FA0),
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
            SizedBox(width: 20 * scale),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poltawskiNowy(
                  fontSize: 20 * scale,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF000000),
                ),
              ),
            ),
            SizedBox(
              width: 26 * scale,
              height: 26 * scale,
              child: Center(
                child: Image.asset(
                  'assets/profile/icon_arrow.png',
                  width: 22 * scale,
                  height: 20 * scale,
                  fit: BoxFit.contain,
                  color: const Color(0xFF6B3FA0),
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Garis Pemisah Menu Presisi Figma: Line 45, 46, 47 (Stroke #000000 20%)
class _FigmaDivider extends StatelessWidget {
  const _FigmaDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 1.0,
      color: Colors.black.withValues(alpha: 0.20),
    );
  }
}
