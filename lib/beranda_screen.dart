import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ewallet_screen.dart';
import 'transfer_screen.dart';
import 'topup_screen.dart';
import 'ppob_screen.dart';
import 'gold_screen.dart';
import 'game_screen.dart';
import 'koin_screen.dart';
import 'history_screen.dart';
import 'user_profile_tab_screen.dart';
import 'notification_screen.dart';
import 'daftar_menu_screen.dart';
import 'core/wallet_service.dart';
import 'core/xema_hover_scale.dart';
import 'core/xema_motion.dart';

class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  int _currentTabIndex = 0;
  int _currentBannerIndex = 0;
  bool _isBalanceVisible = true;
  late final PageController _bannerPageController;
  Timer? _bannerAutoTimer;

  final List<String> _bannerAssets = [
    'assets/images/banner_promo_yellow.png',
    'assets/images/banner_qris_blue.png',
    'assets/images/banner_warning_red.png',
  ];

  @override
  void initState() {
    super.initState();
    _bannerPageController = PageController(viewportFraction: 0.78);
    _bannerAutoTimer =
        Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (!mounted ||
          _currentTabIndex != 0 ||
          !_bannerPageController.hasClients) {
        return;
      }
      final nextIndex = (_currentBannerIndex + 1) % _bannerAssets.length;
      _bannerPageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 580),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _bannerAutoTimer?.cancel();
    _bannerPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: IndexedStack(
        index: _currentTabIndex,
        children: [
          _buildHomeTab(),
          const HistoryScreen(),
          const NotificationScreen(),
          const UserProfileTabScreen(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHomeTab() {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = screenWidth / 373.0;
    final statusBarTop = MediaQuery.of(context).padding.top;

    // Padding horizontal kartu menu tengah (24 * scale)
    final cardPadding = 24.0 * scale;

    // Posisi User Pill: digeser ke kanan agar sejajar lurus dengan tombol Transfer (36 * scale)
    final pillLeftMargin = 36.0 * scale;

    // Posisi Total Saldo & Rp: rata kanan sedikit lebih masuk dibanding ikon kontak (44 * scale)
    final saldoLeftMargin = 44.0 * scale;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // ==================== 1. HEADER UNGU FIGMA ====================
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              0,
              statusBarTop > 0 ? statusBarTop + (12 * scale) : 48 * scale,
              cardPadding,
              14 * scale,
            ),
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/beranda_header_bubble_hd.png'),
                fit: BoxFit.cover,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris 1: Logo Xema di Pojok Kanan Atas (diturunkan sedikit agar tidak mepet status bar)
                Align(
                  alignment: Alignment.topRight,
                  child: Image.asset(
                    'assets/images/xema_header_logo_flawless.png',
                    height: 36 * scale,
                    fit: BoxFit.contain,
                  ),
                ),

                SizedBox(height: 6 * scale),

                // Baris 2: Pill Pengguna (Digeser ke kanan, sejajar dengan elemen Transfer)
                Padding(
                  padding: EdgeInsets.only(left: pillLeftMargin),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10 * scale,
                      vertical: 6 * scale,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(30 * scale),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ValueListenableBuilder<Uint8List?>(
                          valueListenable:
                              WalletService.userAvatarBytesNotifier,
                          builder: (context, avatarBytes, _) {
                            return Container(
                              width: 38 * scale,
                              height: 38 * scale,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: avatarBytes != null
                                  ? ClipOval(
                                      child: Image.memory(
                                        avatarBytes,
                                        width: 38 * scale,
                                        height: 38 * scale,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : Icon(
                                      Icons.person,
                                      color: const Color(0xFFCA31FF),
                                      size: 26 * scale,
                                    ),
                            );
                          },
                        ),
                        SizedBox(width: 8 * scale),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ValueListenableBuilder<String>(
                              valueListenable: WalletService.userNameNotifier,
                              builder: (context, userName, _) {
                                return Text(
                                  userName.toUpperCase(),
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5 * scale,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                );
                              },
                            ),
                            ValueListenableBuilder<String>(
                              valueListenable: WalletService.userPhoneNotifier,
                              builder: (context, _, __) {
                                return Text(
                                  WalletService.formattedUserPhone,
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 11.5 * scale,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.95),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        SizedBox(width: 8 * scale),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16 * scale),

                // Baris 3: Label Total Saldo
                Padding(
                  padding: EdgeInsets.only(left: saldoLeftMargin),
                  child: Text(
                    'Total Saldo',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5 * scale,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),

                SizedBox(height: 6 * scale),

                // Baris 4: Nominal Saldo + Ikon Mata Toggle Buka/Tutup di sebelah kanan
                Padding(
                  padding: EdgeInsets.only(left: saldoLeftMargin),
                  child: Row(
                    children: [
                      Text(
                        'Rp  ',
                        style: GoogleFonts.poppins(
                          fontSize: 15.5 * scale,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isBalanceVisible = !_isBalanceVisible;
                          });
                        },
                        child: XemaShimmerSweep(
                          borderRadius: BorderRadius.circular(16 * scale),
                          period: const Duration(milliseconds: 4200),
                          highlightOpacity: 0.24,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14 * scale,
                              vertical: 5 * scale,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(16 * scale),
                            ),
                            child: ValueListenableBuilder<double>(
                              valueListenable: WalletService.saldoNotifier,
                              builder: (context, saldoVal, _) {
                                return AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.2),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                                  child: _isBalanceVisible
                                      ? TweenAnimationBuilder<double>(
                                          key: ValueKey<double>(saldoVal),
                                          tween: Tween<double>(
                                            begin: 0,
                                            end: saldoVal,
                                          ),
                                          duration: const Duration(
                                              milliseconds: 950),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, animatedSaldo, _) {
                                            return Text(
                                              WalletService.formatRupiah(
                                                animatedSaldo.round(),
                                              ),
                                              style: GoogleFonts.poppins(
                                                fontSize: 19 * scale,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                                letterSpacing: 0.5,
                                              ),
                                            );
                                          },
                                        )
                                      : Text(
                                          '••••••••',
                                          key: const ValueKey<String>('hidden'),
                                          style: GoogleFonts.poppins(
                                            fontSize: 19 * scale,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            letterSpacing: 2.5,
                                          ),
                                        ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10 * scale),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setState(() {
                            _isBalanceVisible = !_isBalanceVisible;
                          });
                        },
                        child: Container(
                          width: 34 * scale,
                          height: 34 * scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1.0,
                            ),
                          ),
                          child: Icon(
                            _isBalanceVisible
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            color: Colors.white,
                            size: 18 * scale,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Jarak presisi dari Header ke Menu Card
          SizedBox(height: 10 * scale),

          // ==================== 2. KARTU GRID MENU ASLI 1:1 FIGMA ====================
          XemaEntrance(
            delay: const Duration(milliseconds: 160),
            offsetY: 20,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: cardPadding),
              child: SizedBox(
                width: double.infinity,
                child: AspectRatio(
                  aspectRatio: 324 / 200,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          'assets/images/figma_artboard_menu.png',
                          fit: BoxFit.fill,
                        ),
                      ),
                      // Tap targets transparan untuk 8 tombol menu
                      Column(
                        children: [
                          // Baris 1: TRANSFER, ISI SALDO, PULSA & KUOTA, PLN
                          Expanded(
                            child: Row(
                              children: [
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const TransferScreen()),
                                  ),
                                ),
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const TopUpScreen()),
                                  ),
                                ),
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const PpobScreen(initialTab: 0)),
                                  ),
                                ),
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const PpobScreen(initialTab: 1)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Baris 2: E-WALLET, INVESTASI EMAS, TOP UP GAME, MENU
                          Expanded(
                            child: Row(
                              children: [
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const EwalletScreen()),
                                  ),
                                ),
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const GoldScreen()),
                                  ),
                                ),
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const GameScreen()),
                                  ),
                                ),
                                _buildMenuTapBox(
                                  () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const DaftarMenuScreen()),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Jarak presisi dari Menu Card ke Promo Banner
          SizedBox(height: 12 * scale),

          // ==================== 3. BANNER PROMO AUTO-CAROUSEL + INDIKATOR ====================
          XemaEntrance(
            delay: const Duration(milliseconds: 260),
            offsetY: 20,
            child: Column(
              children: [
                SizedBox(
                  height: 96 * scale,
                  child: RepaintBoundary(
                    child: PageView.builder(
                      controller: _bannerPageController,
                      padEnds: false,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _bannerAssets.length,
                      onPageChanged: (idx) {
                        if (mounted) setState(() => _currentBannerIndex = idx);
                      },
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: EdgeInsets.only(
                            left: index == 0 ? cardPadding : 10 * scale,
                            right: index == _bannerAssets.length - 1
                                ? cardPadding
                                : 0,
                          ),
                          child: XemaHoverScale(
                            enableGlow: true,
                            glowBorderRadius: BorderRadius.circular(18 * scale),
                            child: GestureDetector(
                              onTap: () {
                                if (index == 0) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const PpobScreen(initialTab: 0)),
                                  );
                                }
                              },
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(16 * scale),
                                child: Image.asset(
                                  _bannerAssets[index],
                                  fit: BoxFit.fill,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SizedBox(height: 6 * scale),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_bannerAssets.length, (idx) {
                    final active = idx == _currentBannerIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      margin: EdgeInsets.symmetric(horizontal: 3.5 * scale),
                      height: 6 * scale,
                      width: active ? 20 * scale : 6 * scale,
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFFCA31FF)
                            : const Color(0xFFDDC2EB),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),

          SizedBox(height: 10 * scale),

          // ==================== 4. KARTU XEMA POIN ASLI FIGMA (ANGKA POIN DINAMIS) ====================
          XemaEntrance(
            delay: const Duration(milliseconds: 360),
            offsetY: 20,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: cardPadding),
              child: XemaHoverScale(
                enableGlow: true,
                glowBorderRadius: BorderRadius.circular(18 * scale),
                child: XemaShimmerSweep(
                  borderRadius: BorderRadius.circular(18 * scale),
                  period: const Duration(milliseconds: 3000),
                  highlightOpacity: 0.28,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const KoinScreen()),
                      );
                    },
                    child: SizedBox(
                      width: double.infinity,
                      child: AspectRatio(
                        aspectRatio: 340 / 135,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final cardW = constraints.maxWidth;
                            final cardH = constraints.maxHeight;
                            return Stack(
                              children: [
                                Positioned.fill(
                                  child: Image.asset(
                                    'assets/images/figma_poin_card_exact.png',
                                    fit: BoxFit.fill,
                                  ),
                                ),
                                // Hanya timpa area angka XEMA POIN di kartu Figma agar icon & desain asli tetap utuh
                                Positioned(
                                  left: cardW * (98 / 340),
                                  width: cardW * (198 / 340),
                                  top: cardH * (31 / 135),
                                  height: cardH * (25 / 135),
                                  child: Container(
                                    color: Colors.white,
                                    alignment: Alignment.centerLeft,
                                    child: ValueListenableBuilder<int>(
                                      valueListenable:
                                          WalletService.pointsNotifier,
                                      builder: (context, pts, _) {
                                        return FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            'XEMA POIN: ${WalletService.formatRupiah(pts)}!',
                                            style: GoogleFonts.robotoSlab(
                                              fontSize: 16.2 * scale,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF18181B),
                                              letterSpacing: 0.1,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Jarak rapi antara kartu Xema Poin dan Bottom Navigation
          SizedBox(height: 32 * scale),
        ],
      ),
    );
  }

  // ==================== 5. BOTTOM NAVIGATION BAR UNGU MUDA KACA (#F3D8FF KONSISTEN) ====================
  Widget _buildBottomNav() {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = (screenWidth / 373.0).clamp(0.85, 1.3);
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final navHeight = 64 * scale;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22 * scale)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x20772096),
              blurRadius: 18,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22 * scale)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF3D8FF),
                border: Border(
                  top: BorderSide(
                    color: Color(0xCCE5B8FB),
                    width: 1.2,
                  ),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomPadding),
                child: SizedBox(
                  height: navHeight,
                  child: Row(
                    children: [
                      _buildGlassTabItem(
                        index: 0,
                        label: 'HOME',
                        iconAssetPath: 'assets/icons/home_nav_icon.png',
                        scale: scale,
                      ),
                      _buildGlassTabItem(
                        index: 1,
                        label: 'HISTORY',
                        iconAssetPath: 'assets/icons/history_nav_icon.png',
                        scale: scale,
                      ),
                      _buildGlassTabItem(
                        index: 2,
                        label: 'INBOX',
                        iconAssetPath: 'assets/icons/inbox_nav_icon.png',
                        scale: scale,
                      ),
                      _buildGlassTabItem(
                        index: 3,
                        label: 'USER',
                        iconAssetPath: 'assets/icons/user_nav_icon.png',
                        scale: scale,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTapBox(VoidCallback onTap) {
    return Expanded(
      child: XemaHoverScale(
        hoverScale: 1.06,
        pressScale: 0.90,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            hoverColor: const Color(0x28CA31FF),
            splashColor: const Color(0x48CA31FF),
            highlightColor: const Color(0x28CA31FF),
            onTap: onTap,
          ),
        ),
      ),
    );
  }

  Widget _buildGlassTabItem({
    required int index,
    required String label,
    required String iconAssetPath,
    required double scale,
  }) {
    final isSelected = _currentTabIndex == index;

    return Expanded(
      child: XemaHoverScale(
        hoverScale: 1.04,
        pressScale: 0.94,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() {
              _currentTabIndex = index;
            });
          },
          child: Center(
            child: AnimatedScale(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              scale: isSelected ? 1.06 : 0.98,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isSelected ? 1.0 : 0.55,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      iconAssetPath,
                      width: 24 * scale,
                      height: 24 * scale,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(height: 3 * scale),
                    Text(
                      label,
                      style: GoogleFonts.cormorantGaramond(
                        fontSize: 11 * scale,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w700,
                        color: const Color(0xFF54086D),
                        letterSpacing: 0.4,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
