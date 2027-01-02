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
import 'core/api_service.dart';
import 'core/app_icons.dart';
import 'core/wallet_service.dart';
import 'core/xema_hover_scale.dart';
import 'core/xema_motion.dart';

class BerandaScreen extends StatefulWidget {
  final int initialTabIndex;

  const BerandaScreen({super.key, this.initialTabIndex = 0});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen>
    with WidgetsBindingObserver {
  late int _currentTabIndex;
  int _currentBannerIndex = 0;
  bool _isBalanceVisible = true;
  late final PageController _bannerPageController;
  Timer? _bannerAutoTimer;
  Timer? _syncTimer;

  void _refreshLiveAccountData() {
    if (!mounted || ApiService.authToken == null) return;
    unawaited(ApiService.fetchWallet());
    unawaited(ApiService.fetchTransactions());
    unawaited(ApiService.fetchNotifications());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshLiveAccountData();
    }
  }

  final List<String> _bannerAssets = [
    'assets/images/banner_promo_yellow.png',
    'assets/images/banner_qris_blue.png',
    'assets/images/banner_warning_red.png',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentTabIndex = widget.initialTabIndex.clamp(0, 3);
    _bannerPageController = PageController(viewportFraction: 0.88);
    _syncTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      _refreshLiveAccountData();
    });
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
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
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
          // ==================== 1. HEADER UNGU ADMIN KALEM ====================
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF7849B0),
                  Color(0xFF8A59BD),
                  Color(0xFF9867C5),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(24 * scale),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(24 * scale),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -36 * scale,
                    right: -24 * scale,
                    child: Container(
                      width: 150 * scale,
                      height: 150 * scale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -48 * scale,
                    left: -30 * scale,
                    child: Container(
                      width: 170 * scale,
                      height: 170 * scale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      0,
                      statusBarTop > 0 ? statusBarTop + (12 * scale) : 48 * scale,
                      cardPadding,
                      18 * scale,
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
                              color: Colors.white.withValues(alpha: 0.16),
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
                                              color: const Color(0xFF7E51B3),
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
                                      valueListenable:
                                          WalletService.userNameNotifier,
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
                                      valueListenable:
                                          WalletService.userPhoneNotifier,
                                      builder: (context, _, __) {
                                        return Text(
                                          WalletService.formattedUserPhone,
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 11.5 * scale,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white
                                                .withValues(alpha: 0.92),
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
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ),

                        SizedBox(height: 6 * scale),

                        // Baris 4: Nominal Saldo + Ikon Mata Toggle Buka/Tutup di sebelah kanan
                        Padding(
                          padding: EdgeInsets.only(left: saldoLeftMargin),
                          child: ValueListenableBuilder<double>(
                            valueListenable: WalletService.saldoNotifier,
                            builder: (context, saldoVal, _) {
                              return XemaBalanceRevealRow(
                                balanceText: WalletService.formatRupiah(
                                    saldoVal.round()),
                                isVisible: _isBalanceVisible,
                                scale: scale,
                                onToggle: () {
                                  setState(() {
                                    _isBalanceVisible = !_isBalanceVisible;
                                  });
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Jarak nyaman dari Header ke Menu Card
          SizedBox(height: 16 * scale),

          // ==================== 2. KARTU GRID MENU UNGU IRIS + IKON ASLI ====================
          XemaEntrance(
            delay: const Duration(milliseconds: 120),
            offsetY: 16,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: cardPadding),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * scale,
                  vertical: 16 * scale,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF9867C5),
                  borderRadius: BorderRadius.circular(22 * scale),
                  border: Border.all(
                    color: const Color(0xFF7E51B3),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B3FA0).withValues(alpha: 0.25),
                      blurRadius: 14 * scale,
                      offset: Offset(0, 5 * scale),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMenuTile(
                          label: 'Transfer',
                          scale: scale,
                          icon: Icon(
                            Icons.send_outlined,
                            color: const Color(0xFF6B3FA0),
                            size: 25 * scale,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const TransferScreen()),
                          ),
                        ),
                        _buildMenuTile(
                          label: 'Isi Saldo',
                          scale: scale,
                          icon: Image.asset(
                            AppIcons.icTopupNavbar,
                            width: 26 * scale,
                            height: 26 * scale,
                            color: const Color(0xFF6B3FA0),
                            fit: BoxFit.contain,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const TopUpScreen()),
                          ),
                        ),
                        _buildMenuTile(
                          label: 'Pulsa &\nKuota',
                          scale: scale,
                          icon: Image.asset(
                            'assets/icons/phone_wifi_figma.png',
                            width: 27 * scale,
                            height: 27 * scale,
                            color: const Color(0xFF6B3FA0),
                            fit: BoxFit.contain,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PpobScreen(initialTab: 0)),
                          ),
                        ),
                        _buildMenuTile(
                          label: 'PLN',
                          scale: scale,
                          icon: Image.asset(
                            'assets/images/pln_exact_logo.png',
                            width: 28 * scale,
                            height: 28 * scale,
                            fit: BoxFit.contain,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PpobScreen(initialTab: 1)),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMenuTile(
                          label: 'E-Wallet',
                          scale: scale,
                          icon: Icon(
                            Icons.account_balance_wallet_rounded,
                            color: const Color(0xFF6B3FA0),
                            size: 25 * scale,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const EwalletScreen()),
                          ),
                        ),
                        _buildMenuTile(
                          label: 'Investasi\nEmas',
                          scale: scale,
                          icon: Icon(
                            Icons.bar_chart_rounded,
                            color: const Color(0xFFF59E0B),
                            size: 28 * scale,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const GoldScreen()),
                          ),
                        ),
                        _buildMenuTile(
                          label: 'Top Up\nGame',
                          scale: scale,
                          icon: Icon(
                            Icons.sports_esports_outlined,
                            color: const Color(0xFF6B3FA0),
                            size: 26 * scale,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const GameScreen()),
                          ),
                        ),
                        _buildMenuTile(
                          label: 'Menu',
                          scale: scale,
                          icon: Icon(
                            Icons.grid_view_rounded,
                            color: const Color(0xFF9867C5),
                            size: 25 * scale,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const DaftarMenuScreen()),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Jarak nyaman dari Menu Card ke Promo Banner
          SizedBox(height: 16 * scale),

          // ==================== 3. BANNER PROMO AUTO-CAROUSEL (LEGA & NYAMAN DIBACA) ====================
          XemaEntrance(
            delay: const Duration(milliseconds: 260),
            offsetY: 20,
            child: Column(
              children: [
                SizedBox(
                  height: 112 * scale,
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
                              child: _buildCalmBannerCard(index, scale),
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
                            ? const Color(0xFF9867C5)
                            : const Color(0xFFEFE8F8),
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
    return XemaBottomNavBar(
      selectedIndex: _currentTabIndex,
      onTabSelected: (index) {
        setState(() {
          _currentTabIndex = index;
        });
        _refreshLiveAccountData();
      },
    );
  }

  Widget _buildMenuTile({
    required String label,
    required double scale,
    required Widget icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: XemaHoverScale(
        hoverScale: 1.04,
        pressScale: 0.94,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14 * scale),
            hoverColor: const Color(0x167E51B3),
            splashColor: const Color(0x287E51B3),
            highlightColor: const Color(0x167E51B3),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 4 * scale,
                vertical: 4 * scale,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 50 * scale,
                    height: 50 * scale,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15 * scale),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6 * scale,
                          offset: Offset(0, 2 * scale),
                        ),
                      ],
                    ),
                    child: Center(child: icon),
                  ),
                  SizedBox(height: 7 * scale),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.robotoSlab(
                      fontSize: 10.5 * scale,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalmBannerCard(int index, double scale) {
    final ({
      String badge,
      String title,
      String subtitle,
      Color bg,
      Color border,
      Color badgeBg,
      Color badgeText,
      Color titleColor,
      Color subtitleColor,
      Color iconBg,
      Color iconColor,
      IconData icon,
    }) spec = switch (index) {
      0 => (
          badge: 'PROMO',
          title: 'Diskon Pulsa s/d 30%',
          subtitle: 'Isi pulsa & kuota lebih hemat setiap hari',
          bg: const Color(0xFFFFFBEB),
          border: const Color(0xFFFDE68A),
          badgeBg: const Color(0xFFFEF3C7),
          badgeText: const Color(0xFFB45309),
          titleColor: const Color(0xFF78350F),
          subtitleColor: const Color(0xFF92400E),
          iconBg: const Color(0xFFFEF3C7),
          iconColor: const Color(0xFFD97706),
          icon: Icons.local_offer_rounded,
        ),
      1 => (
          badge: 'PRAKTIS',
          title: 'Bayar & Belanja Pakai Xema',
          subtitle: 'Transaksi cepat dan aman di mana saja',
          bg: const Color(0xFFF0F7FF),
          border: const Color(0xFFBFDBFE),
          badgeBg: const Color(0xFFDBEAFE),
          badgeText: const Color(0xFF1D4ED8),
          titleColor: const Color(0xFF1E3A8A),
          subtitleColor: const Color(0xFF3B5998),
          iconBg: const Color(0xFFDBEAFE),
          iconColor: const Color(0xFF2563EB),
          icon: Icons.qr_code_scanner_rounded,
        ),
      _ => (
          badge: 'WASPADA PENIPUAN',
          title: 'Jaga Kerahasiaan Kode OTP',
          subtitle: 'Jangan berikan ke siapa pun, termasuk pihak Xema',
          bg: const Color(0xFFFFF5F5),
          border: const Color(0xFFFECACA),
          badgeBg: const Color(0xFFFEE2E2),
          badgeText: const Color(0xFFB91C1C),
          titleColor: const Color(0xFF7F1D1D),
          subtitleColor: const Color(0xFF991B1B),
          iconBg: const Color(0xFFFEE2E2),
          iconColor: const Color(0xFFDC2626),
          icon: Icons.verified_user_rounded,
        ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 16 * scale,
        vertical: 12 * scale,
      ),
      decoration: BoxDecoration(
        color: spec.bg,
        borderRadius: BorderRadius.circular(18 * scale),
        border: Border.all(color: spec.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10 * scale,
            offset: Offset(0, 3 * scale),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8 * scale,
                    vertical: 2.5 * scale,
                  ),
                  decoration: BoxDecoration(
                    color: spec.badgeBg,
                    borderRadius: BorderRadius.circular(6 * scale),
                  ),
                  child: Text(
                    spec.badge,
                    style: GoogleFonts.poppins(
                      fontSize: 9.5 * scale,
                      fontWeight: FontWeight.w700,
                      color: spec.badgeText,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                SizedBox(height: 6 * scale),
                Text(
                  spec.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5 * scale,
                    fontWeight: FontWeight.w700,
                    color: spec.titleColor,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 3 * scale),
                Text(
                  spec.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5 * scale,
                    fontWeight: FontWeight.w500,
                    color: spec.subtitleColor,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12 * scale),
          Container(
            width: 48 * scale,
            height: 48 * scale,
            decoration: BoxDecoration(
              color: spec.iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              spec.icon,
              color: spec.iconColor,
              size: 25 * scale,
            ),
          ),
        ],
      ),
    );
  }
}

class XemaBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const XemaBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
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
              color: Color(0x207E51B3),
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
                color: Color(0xFFEFE8F8),
                border: Border(
                  top: BorderSide(
                    color: Color(0xCCD8C7EB),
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
                        iconAssetPath: 'assets/icons/home_nav_icon_inactive.png',
                        activeIconAssetPath: 'assets/icons/home_nav_icon.png',
                        scale: scale,
                      ),
                      _buildGlassTabItem(
                        index: 1,
                        label: 'HISTORY',
                        iconAssetPath: 'assets/icons/history_nav_icon.png',
                        activeIconAssetPath:
                            'assets/icons/history_nav_icon_active.png',
                        scale: scale,
                      ),
                      _buildGlassTabItem(
                        index: 2,
                        label: 'INBOX',
                        iconAssetPath: 'assets/icons/inbox_nav_icon.png',
                        activeIconAssetPath:
                            'assets/icons/inbox_nav_icon_active.png',
                        scale: scale,
                      ),
                      _buildGlassTabItem(
                        index: 3,
                        label: 'USER',
                        iconAssetPath: 'assets/icons/user_nav_icon.png',
                        activeIconAssetPath:
                            'assets/icons/user_nav_icon_active.png',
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

  Widget _buildGlassTabItem({
    required int index,
    required String label,
    required String iconAssetPath,
    required String activeIconAssetPath,
    required double scale,
  }) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: XemaHoverScale(
        hoverScale: 1.04,
        pressScale: 0.94,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTabSelected(index),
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
                      isSelected ? activeIconAssetPath : iconAssetPath,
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
                        color: const Color(0xFF6B3FA0),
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

class XemaBalanceRevealRow extends StatelessWidget {
  final String balanceText;
  final bool isVisible;
  final double scale;
  final VoidCallback onToggle;

  const XemaBalanceRevealRow({
    super.key,
    required this.balanceText,
    required this.isVisible,
    required this.scale,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Rp  ',
          style: GoogleFonts.poppins(
            fontSize: 15.5 * scale,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Flexible(
          child: GestureDetector(
            key: const Key('balance-pill-toggle'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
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
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedCrossFade(
                    duration: const Duration(milliseconds: 200),
                    firstCurve: Curves.easeOut,
                    secondCurve: Curves.easeOut,
                    sizeCurve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    crossFadeState: isVisible
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: Text(
                      '••••••••',
                      style: GoogleFonts.poppins(
                        fontSize: 19 * scale,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 2.5,
                      ),
                    ),
                    secondChild: Text(
                      balanceText,
                      style: GoogleFonts.poppins(
                        fontSize: 19 * scale,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 10 * scale),
        GestureDetector(
          key: const Key('balance-eye-toggle'),
          behavior: HitTestBehavior.opaque,
          onTap: onToggle,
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
              isVisible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              color: Colors.white,
              size: 18 * scale,
            ),
          ),
        ),
      ],
    );
  }
}
