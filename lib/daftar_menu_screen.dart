import 'package:flutter/material.dart';
import 'transfer_screen.dart';
import 'topup_screen.dart';
import 'ppob_screen.dart';
import 'core/game_catalog.dart';
import 'top_up_game_diamonds_screen.dart';
import 'gold_screen.dart';
import 'ewallet_dana_input_screen.dart';
import 'ewallet_screen.dart';
import 'tarik_tunai_screen.dart';
import 'beranda_screen.dart';
import 'ekspedisi_screen.dart';

class DaftarMenuScreen extends StatelessWidget {
  const DaftarMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = screenWidth / 373.0;
    
    // Tinggi Header Ungu Presisi Figma (rasio 120 / 577)
    final headerHeight = screenWidth * (120.0 / 577.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ==================== 1. HEADER UNGU ASLI FIGMA ====================
            SizedBox(
              width: screenWidth,
              height: headerHeight,
              child: Stack(
                children: [
                  // Latar Belakang Header Asli Figma (Motif Bubble + Logo XEMA)
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/figma_daftar_menu_header_clean_bg.png',
                      fit: BoxFit.fill,
                    ),
                  ),

                  // ==================== TOMBOL KEMBALI (BACK ARROW) ====================
                  // Area sentuh luas & presisi di pojok kiri atas
                  Positioned(
                    left: 2 * scale,
                    top: (headerHeight / 2) - (32 * scale),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(32 * scale),
                        splashColor: Colors.white.withValues(alpha: 0.3),
                        highlightColor: Colors.white.withValues(alpha: 0.15),
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const BerandaScreen()),
                            );
                          }
                        },
                        child: Container(
                          width: 68 * scale,
                          height: 64 * scale,
                          alignment: Alignment.center,
                          child: Image.asset(
                            'assets/images/figma_daftar_menu_arrow_icon.png',
                            width: 26 * scale,
                            height: 24 * scale,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ==================== JARAK PUTIH PRESISI FIGMA ====================
            // Gap latar putih asli Figma antara bawah header ungu dan atas kartu menu
            SizedBox(height: 18 * scale),

            // ==================== 2. KARTU MENU LAVENDER 1:1 FIGMA ====================
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20 * scale),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24 * scale),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 18 * scale,
                      offset: Offset(0, 8 * scale),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24 * scale),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = constraints.maxWidth;
                      final cardHeight = cardWidth * (1492.0 / 710.0);

                      return SizedBox(
                        width: cardWidth,
                        height: cardHeight,
                        child: Stack(
                          children: [
                            // Visual Kartu Asli Figma
                            Positioned.fill(
                              child: Image.asset(
                                'assets/images/figma_daftar_menu_card_tarik_tunai.png',
                                fit: BoxFit.fill,
                              ),
                            ),

                            // ==================== TAP TARGETS FITUR ====================
                            // 1. TRANSFER BANK (Ikon Bank ungu)
                            _buildTapBox(
                              left: cardWidth * (20 / 710),
                              top: cardHeight * (70 / 1492),
                              width: cardWidth * (170 / 710),
                              height: cardHeight * (200 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TransferScreen()),
                              ),
                            ),

                            // SeaBank
                            _buildTapBox(
                              left: cardWidth * (220 / 710),
                              top: cardHeight * (70 / 1492),
                              width: cardWidth * (220 / 710),
                              height: cardHeight * (100 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TransferScreen()),
                              ),
                            ),

                            // Bank BRI
                            _buildTapBox(
                              left: cardWidth * (450 / 710),
                              top: cardHeight * (70 / 1492),
                              width: cardWidth * (230 / 710),
                              height: cardHeight * (100 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TransferScreen()),
                              ),
                            ),

                            // BCA
                            _buildTapBox(
                              left: cardWidth * (220 / 710),
                              top: cardHeight * (175 / 1492),
                              width: cardWidth * (220 / 710),
                              height: cardHeight * (100 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TransferScreen()),
                              ),
                            ),

                            // BSI
                            _buildTapBox(
                              left: cardWidth * (450 / 710),
                              top: cardHeight * (175 / 1492),
                              width: cardWidth * (230 / 710),
                              height: cardHeight * (100 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TransferScreen()),
                              ),
                            ),

                            // 2. TRANSFER E-WALLET (Ikon Wallet ungu)
                            _buildTapBox(
                              left: cardWidth * (20 / 710),
                              top: cardHeight * (280 / 1492),
                              width: cardWidth * (170 / 710),
                              height: cardHeight * (190 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const EwalletScreen()),
                              ),
                            ),

                            // DANA
                            _buildTapBox(
                              left: cardWidth * (220 / 710),
                              top: cardHeight * (285 / 1492),
                              width: cardWidth * (220 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EwalletDanaInputScreen(
                                    merchantName: 'DANA',
                                    merchantIconPath:
                                        'assets/images/ewallet_dana_icon.png',
                                    minDigits: 10,
                                    maxDigits: 13,
                                  ),
                                ),
                              ),
                            ),

                            // xema
                            _buildTapBox(
                              left: cardWidth * (450 / 710),
                              top: cardHeight * (285 / 1492),
                              width: cardWidth * (230 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EwalletDanaInputScreen(
                                    merchantName: 'Xema',
                                    merchantIconPath:
                                        'assets/images/ewallet_xema_icon.png',
                                    minDigits: 10,
                                    maxDigits: 13,
                                  ),
                                ),
                              ),
                            ),

                            // GoPay
                            _buildTapBox(
                              left: cardWidth * (220 / 710),
                              top: cardHeight * (385 / 1492),
                              width: cardWidth * (220 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EwalletDanaInputScreen(
                                    merchantName: 'GoPay',
                                    merchantIconPath:
                                        'assets/images/ewallet_gopay_icon.png',
                                    minDigits: 10,
                                    maxDigits: 13,
                                  ),
                                ),
                              ),
                            ),

                            // ShopeePay
                            _buildTapBox(
                              left: cardWidth * (450 / 710),
                              top: cardHeight * (385 / 1492),
                              width: cardWidth * (230 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EwalletDanaInputScreen(
                                    merchantName: 'ShopeePay',
                                    merchantIconPath:
                                        'assets/images/ewallet_shopee_icon.png',
                                    minDigits: 10,
                                    maxDigits: 13,
                                  ),
                                ),
                              ),
                            ),

                            // 3. ISI SALDO (Indomaret & Alfamart)
                            // Indomaret
                            _buildTapBox(
                              left: cardWidth * (30 / 710),
                              top: cardHeight * (550 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (110 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TopUpScreen()),
                              ),
                            ),

                            // Alfamart
                            _buildTapBox(
                              left: cardWidth * (360 / 710),
                              top: cardHeight * (550 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (110 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TopUpScreen()),
                              ),
                            ),

                            // 4. TARIK TUNAI
                            _buildTapBox(
                              left: cardWidth * (20 / 710),
                              top: cardHeight * (690 / 1492),
                              width: cardWidth * (300 / 710),
                              height: cardHeight * (145 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TarikTunaiScreen()),
                              ),
                            ),

                            // 5. PULSA & KUOTA (Telkomsel)
                            _buildTapBox(
                              left: cardWidth * (30 / 710),
                              top: cardHeight * (910 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (100 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const PpobScreen(initialTab: 0)),
                              ),
                            ),

                            // 6. TOP UP GAME
                            // Mobile Legends Bang Bang
                            _buildTapBox(
                              left: cardWidth * (30 / 710),
                              top: cardHeight * (1090 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const TopUpGameDiamondsScreen(
                                    game: GameCatalog.mlbb,
                                  ),
                                ),
                              ),
                            ),

                            // Free Fire
                            _buildTapBox(
                              left: cardWidth * (360 / 710),
                              top: cardHeight * (1090 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const TopUpGameDiamondsScreen(
                                    game: GameCatalog.freeFire,
                                  ),
                                ),
                              ),
                            ),

                            // PUBG Mobile
                            _buildTapBox(
                              left: cardWidth * (30 / 710),
                              top: cardHeight * (1190 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const TopUpGameDiamondsScreen(
                                    game: GameCatalog.pubg,
                                  ),
                                ),
                              ),
                            ),

                            // Roblox
                            _buildTapBox(
                              left: cardWidth * (360 / 710),
                              top: cardHeight * (1190 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (90 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const TopUpGameDiamondsScreen(
                                    game: GameCatalog.roblox,
                                  ),
                                ),
                              ),
                            ),

                            // 7. BELI EMAS & LISTRIK
                            // EMAS
                            _buildTapBox(
                              left: cardWidth * (40 / 710),
                              top: cardHeight * (1350 / 1492),
                              width: cardWidth * (300 / 710),
                              height: cardHeight * (130 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const GoldScreen()),
                              ),
                            ),

                            // LISTRIK
                            _buildTapBox(
                              left: cardWidth * (360 / 710),
                              top: cardHeight * (1350 / 1492),
                              width: cardWidth * (310 / 710),
                              height: cardHeight * (130 / 1492),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const PpobScreen(initialTab: 1)),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // ==================== 3. KARTU EKSPEDISI, MAPS & MIDTRANS ====================
            Padding(
              padding: EdgeInsets.fromLTRB(20 * scale, 16 * scale, 20 * scale, 0),
              child: Material(
                color: const Color(0xFFF9F0FD),
                borderRadius: BorderRadius.circular(18 * scale),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18 * scale),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const EkspedisiScreen()),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(16 * scale),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18 * scale),
                      border: Border.all(
                        color: const Color(0xFFD373FC),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44 * scale,
                          height: 44 * scale,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCA31FF),
                            borderRadius: BorderRadius.circular(12 * scale),
                          ),
                          child: const Icon(
                            Icons.local_shipping_rounded,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 14 * scale),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ekspedisi & Peta Lokasi',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF52086B),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Cek ongkir JNE/TIKI/POS & pin titik alamat di Maps',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF666666),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: Color(0xFF52086B),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Jarak putih presisi di bagian bawah sesuai Figma
            SizedBox(height: 42 * scale),
          ],
        ),
      ),
    );
  }

  Widget _buildTapBox({
    required double left,
    required double top,
    required double width,
    required double height,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
      ),
    );
  }
}
