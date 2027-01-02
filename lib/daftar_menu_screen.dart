import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'transfer_screen.dart';
import 'topup_screen.dart';
import 'ppob_screen.dart';
import 'core/app_icons.dart';
import 'core/game_catalog.dart';
import 'top_up_game_diamonds_screen.dart';
import 'gold_screen.dart';
import 'ewallet_dana_input_screen.dart';
import 'ewallet_screen.dart';
import 'tarik_tunai_screen.dart';
import 'beranda_screen.dart';
import 'core/xema_hover_scale.dart';

class DaftarMenuScreen extends StatelessWidget {
  const DaftarMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = (screenWidth / 373.0).clamp(0.88, 1.25);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // ==================== 1. HEADER UNGU IRIS BERSIH ====================
          Container(
            width: double.infinity,
            color: const Color(0xFF9867C5),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  10 * scale,
                  10 * scale,
                  20 * scale,
                  14 * scale,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    XemaHoverScale(
                      hoverScale: 1.08,
                      pressScale: 0.92,
                      child: IconButton(
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const BerandaScreen()),
                            );
                          }
                        },
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 28 * scale,
                        ),
                      ),
                    ),
                    Image.asset(
                      'assets/images/xema_header_logo_flawless.png',
                      height: 36 * scale,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ==================== 2. DAFTAR MENU LENGKAP BERJARAK LEGA ====================
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                18 * scale,
                18 * scale,
                18 * scale,
                32 * scale,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: 18 * scale,
                  vertical: 20 * scale,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE8F8),
                  borderRadius: BorderRadius.circular(24 * scale),
                  border: Border.all(
                    color: const Color(0xFFD8C7EB),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B3FA0).withValues(alpha: 0.12),
                      blurRadius: 18 * scale,
                      offset: Offset(0, 8 * scale),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // -------------------------------------------------------
                    // 1. TRANSFER
                    // -------------------------------------------------------
                    _buildSectionTitle(
                      scale: scale,
                      icon: Icon(
                        Icons.send_outlined,
                        color: const Color(0xFF6B3FA0),
                        size: 20 * scale,
                      ),
                      title: 'TRANSFER',
                    ),
                    SizedBox(height: 14 * scale),

                    // Transfer Bank + 4 Bank
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCategoryButton(
                          scale: scale,
                          icon: Icon(
                            Icons.account_balance_rounded,
                            color: const Color(0xFF6B3FA0),
                            size: 30 * scale,
                          ),
                          label: 'Transfer\nBank',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const TransferScreen()),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath: AppIcons.logoSeaBank,
                                      label: 'SeaBank',
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const TransferScreen()),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10 * scale),
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath: AppIcons.logoBri,
                                      label: 'Bank BRI',
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const TransferScreen()),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12 * scale),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath: AppIcons.logoBca,
                                      label: 'BCA',
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const TransferScreen()),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10 * scale),
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath: AppIcons.logoBsi,
                                      label: 'BSI',
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const TransferScreen()),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 20 * scale),

                    // Transfer E-Wallet + 4 Wallet (memakai logo Xema asli seragam)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCategoryButton(
                          scale: scale,
                          icon: Icon(
                            Icons.account_balance_wallet_rounded,
                            color: const Color(0xFF6B3FA0),
                            size: 30 * scale,
                          ),
                          label: 'Transfer\nE-Wallet',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const EwalletScreen()),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath:
                                          'assets/images/ewallet_dana_icon.png',
                                      label: 'DANA',
                                      isCircular: true,
                                      onTap: () => _openEwalletInput(
                                        context,
                                        name: 'DANA',
                                        iconPath:
                                            'assets/images/ewallet_dana_icon.png',
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10 * scale),
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath:
                                          'assets/images/ewallet_xema_icon.png',
                                      label: 'Xema',
                                      isCircular: true,
                                      onTap: () => _openEwalletInput(
                                        context,
                                        name: 'Xema',
                                        iconPath:
                                            'assets/images/ewallet_xema_icon.png',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12 * scale),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath:
                                          'assets/images/ewallet_gopay_icon.png',
                                      label: 'GoPay',
                                      isCircular: true,
                                      onTap: () => _openEwalletInput(
                                        context,
                                        name: 'GoPay',
                                        iconPath:
                                            'assets/images/ewallet_gopay_icon.png',
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10 * scale),
                                  Expanded(
                                    child: _buildItemTile(
                                      scale: scale,
                                      assetPath:
                                          'assets/images/ewallet_shopee_icon.png',
                                      label: 'ShopeePay',
                                      isCircular: true,
                                      onTap: () => _openEwalletInput(
                                        context,
                                        name: 'ShopeePay',
                                        iconPath:
                                            'assets/images/ewallet_shopee_icon.png',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    _buildSectionDivider(scale),

                    // -------------------------------------------------------
                    // 2. ISI SALDO
                    // -------------------------------------------------------
                    _buildSectionTitle(
                      scale: scale,
                      icon: Image.asset(
                        AppIcons.icTopupNavbar,
                        width: 20 * scale,
                        height: 20 * scale,
                        color: const Color(0xFF6B3FA0),
                        fit: BoxFit.contain,
                      ),
                      title: 'ISI SALDO',
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      children: [
                        Expanded(
                          child: _buildItemTile(
                            scale: scale,
                            assetPath: AppIcons.logoIndomaret,
                            label: 'Indomaret',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TopUpScreen(
                                  initialMethodName: 'Indomaret',
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: _buildItemTile(
                            scale: scale,
                            assetPath: AppIcons.logoAlfamart,
                            label: 'Alfamart',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TopUpScreen(
                                  initialMethodName: 'Alfamart / Alfamidi',
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    _buildSectionDivider(scale),

                    // -------------------------------------------------------
                    // 3. TARIK TUNAI
                    // -------------------------------------------------------
                    InkWell(
                      borderRadius: BorderRadius.circular(14 * scale),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const TarikTunaiScreen()),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 4 * scale),
                        child: Row(
                          children: [
                            Container(
                              width: 44 * scale,
                              height: 44 * scale,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(12 * scale),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.payments_rounded,
                                color: const Color(0xFF6B3FA0),
                                size: 26 * scale,
                              ),
                            ),
                            SizedBox(width: 12 * scale),
                            Text(
                              'Tarik Tunai',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 15 * scale,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    _buildSectionDivider(scale),

                    // -------------------------------------------------------
                    // 4. PULSA & KUOTA
                    // -------------------------------------------------------
                    _buildSectionTitle(
                      scale: scale,
                      icon: Image.asset(
                        'assets/icons/phone_wifi_figma.png',
                        width: 20 * scale,
                        height: 20 * scale,
                        color: const Color(0xFF6B3FA0),
                        fit: BoxFit.contain,
                      ),
                      title: 'PULSA & KUOTA',
                    ),
                    SizedBox(height: 14 * scale),
                    _buildItemTile(
                      scale: scale,
                      assetPath: 'assets/images/telkomsel_logo.png',
                      label: 'Telkomsel',
                      isCircular: true,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const PpobScreen(initialTab: 0)),
                      ),
                    ),

                    _buildSectionDivider(scale),

                    // -------------------------------------------------------
                    // 5. TOP UP GAME
                    // -------------------------------------------------------
                    _buildSectionTitle(
                      scale: scale,
                      icon: Icon(
                        Icons.sports_esports_outlined,
                        color: const Color(0xFF6B3FA0),
                        size: 21 * scale,
                      ),
                      title: 'TOP UP GAME',
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      children: [
                        Expanded(
                          child: _buildItemTile(
                            scale: scale,
                            assetPath: GameCatalog.mlbb.gameIcon,
                            label: 'Mobile Legends\nBang Bang',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TopUpGameDiamondsScreen(
                                  game: GameCatalog.mlbb,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: _buildItemTile(
                            scale: scale,
                            assetPath: GameCatalog.freeFire.gameIcon,
                            label: 'Free Fire',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TopUpGameDiamondsScreen(
                                  game: GameCatalog.freeFire,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      children: [
                        Expanded(
                          child: _buildItemTile(
                            scale: scale,
                            assetPath: GameCatalog.pubg.gameIcon,
                            label: 'PUBG Mobile',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TopUpGameDiamondsScreen(
                                  game: GameCatalog.pubg,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: _buildItemTile(
                            scale: scale,
                            assetPath: GameCatalog.roblox.gameIcon,
                            label: 'Roblox',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TopUpGameDiamondsScreen(
                                  game: GameCatalog.roblox,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    _buildSectionDivider(scale),

                    // -------------------------------------------------------
                    // 6. BELI EMAS & LISTRIK (Ikon sama persis dengan Beranda)
                    // -------------------------------------------------------
                    Text(
                      'BELI EMAS & LISTRIK',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionRow(
                            scale: scale,
                            icon: Icon(
                              Icons.bar_chart_rounded,
                              color: const Color(0xFFF59E0B),
                              size: 28 * scale,
                            ),
                            label: 'EMAS',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const GoldScreen()),
                            ),
                          ),
                        ),
                        SizedBox(width: 12 * scale),
                        Expanded(
                          child: _buildActionRow(
                            scale: scale,
                            icon: Image.asset(
                              'assets/images/pln_exact_logo.png',
                              width: 28 * scale,
                              height: 28 * scale,
                              fit: BoxFit.contain,
                            ),
                            label: 'LISTRIK',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const PpobScreen(initialTab: 1)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openEwalletInput(
    BuildContext context, {
    required String name,
    required String iconPath,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EwalletDanaInputScreen(
          merchantName: name,
          merchantIconPath: iconPath,
          minDigits: 10,
          maxDigits: 13,
        ),
      ),
    );
  }

  Widget _buildSectionTitle({
    required double scale,
    required Widget icon,
    required String title,
  }) {
    return Row(
      children: [
        icon,
        SizedBox(width: 8 * scale),
        Text(
          title,
          style: GoogleFonts.robotoSlab(
            fontSize: 15.5 * scale,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionDivider(double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16 * scale),
      child: Divider(
        color: Colors.black.withValues(alpha: 0.14),
        height: 1,
        thickness: 1,
      ),
    );
  }

  Widget _buildCategoryButton({
    required double scale,
    required Widget icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 78 * scale,
      child: InkWell(
        borderRadius: BorderRadius.circular(14 * scale),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6 * scale),
          child: Column(
            children: [
              Container(
                width: 48 * scale,
                height: 48 * scale,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14 * scale),
                ),
                alignment: Alignment.center,
                child: icon,
              ),
              SizedBox(height: 6 * scale),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.robotoSlab(
                  fontSize: 12.5 * scale,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemTile({
    required double scale,
    required String assetPath,
    required String label,
    bool isCircular = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12 * scale),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4 * scale, horizontal: 2 * scale),
        child: Row(
          children: [
            Container(
              width: 38 * scale,
              height: 38 * scale,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: isCircular ? BoxShape.circle : BoxShape.rectangle,
                borderRadius:
                    isCircular ? null : BorderRadius.circular(10 * scale),
              ),
              clipBehavior: Clip.antiAlias,
              padding: isCircular ? EdgeInsets.zero : EdgeInsets.all(3 * scale),
              alignment: Alignment.center,
              child: Image.asset(
                assetPath,
                width: isCircular ? 38 * scale : 32 * scale,
                height: isCircular ? 38 * scale : 32 * scale,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
            SizedBox(width: 8 * scale),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.robotoSlab(
                  fontSize: 12.5 * scale,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionRow({
    required double scale,
    required Widget icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14 * scale),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 4 * scale),
        child: Row(
          children: [
            Container(
              width: 44 * scale,
              height: 44 * scale,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12 * scale),
              ),
              alignment: Alignment.center,
              child: icon,
            ),
            SizedBox(width: 10 * scale),
            Text(
              label,
              style: GoogleFonts.robotoSlab(
                fontSize: 14 * scale,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
