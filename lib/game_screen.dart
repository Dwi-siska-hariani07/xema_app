import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/game_catalog.dart';
import 'top_up_game_diamonds_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  void _openGameTopUp(GameCatalogItem game) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TopUpGameDiamondsScreen(game: game),
      ),
    );
  }

  void _onPromoBannerTapped({
    required GameCatalogItem game,
    required String promoTitle,
    required String promoDesc,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                promoTitle,
                style: GoogleFonts.robotoSlab(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF490B60),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                promoDesc,
                style: GoogleFonts.robotoSlab(
                  fontSize: 13,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _openGameTopUp(game);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFCA31FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    'PILIH NOMINAL ${game.currencyLabel.toUpperCase()}',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ========================================================
            // 1. TOP BAR / APPBAR FIGMA
            // ========================================================
            Container(
              width: double.infinity,
              color: const Color(0xFFD373FC),
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Image.asset(
                      'assets/images/top_bar_header.png',
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 12,
                      width: 72,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Konten Utama (Proporsional & Mengisi Layar Penuh)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    // ========================================================
                    // 2. BANNER PROMO BISA DIGESER & DIKLIK KE GAME TERKAIT
                    // ========================================================
                    SizedBox(
                      height: 112,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _buildBannerItem(
                            'assets/images/game_banner1.png',
                            onTap: () => _onPromoBannerTapped(
                              game: GameCatalog.mlbb,
                              promoTitle: 'Promo Top Up Mobile Legends',
                              promoDesc:
                                  'Top up Diamonds resmi dan instan mulai Rp 1.000 dengan Saldo Xema atau Transfer Bank.',
                            ),
                          ),
                          const SizedBox(width: 14),
                          _buildBannerItem(
                            'assets/images/game_banner2.png',
                            onTap: () => _onPromoBannerTapped(
                              game: GameCatalog.freeFire,
                              promoTitle: 'Promo Top Up Free Fire',
                              promoDesc:
                                  'Beli Diamonds Free Fire resmi, proses instan langsung masuk ke Player ID Anda.',
                            ),
                          ),
                          const SizedBox(width: 14),
                          _buildBannerItem(
                            'assets/images/game_banner3.png',
                            onTap: () => _onPromoBannerTapped(
                              game: GameCatalog.pubg,
                              promoTitle: 'Promo Top Up PUBG Mobile',
                              promoDesc:
                                  'Isi UC PUBG Mobile cepat dan aman menggunakan Saldo Xema Wallet atau VA Bank.',
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ========================================================
                    // 3. JUDUL: Mobile Games
                    // ========================================================
                    Text(
                      'Mobile Games',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF490B60),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // ========================================================
                    // 4. GRID 4 GAME ASLI FIGMA (SEMUA AKTIF KE PAKET MASING-MASING)
                    // ========================================================
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final gridWidth = constraints.maxWidth;
                        final gridHeight = gridWidth * (837 / 638);
                        return SizedBox(
                          width: gridWidth,
                          height: gridHeight,
                          child: Stack(
                            children: [
                              Image.asset(
                                'assets/images/figma_games_grid.png',
                                width: gridWidth,
                                height: gridHeight,
                                fit: BoxFit.fill,
                              ),

                              // Area Sentuh 1: Mobile Legends: Bang Bang
                              Positioned(
                                left: gridWidth * 0.083,
                                top: gridHeight * 0.056,
                                width: gridWidth * 0.332,
                                height: gridHeight * 0.376,
                                child: GestureDetector(
                                  key: const ValueKey('game_card_mlbb'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openGameTopUp(GameCatalog.mlbb),
                                ),
                              ),

                              // Area Sentuh 2: Free Fire
                              Positioned(
                                left: gridWidth * 0.547,
                                top: gridHeight * 0.056,
                                width: gridWidth * 0.332,
                                height: gridHeight * 0.329,
                                child: GestureDetector(
                                  key: const ValueKey('game_card_ff'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      _openGameTopUp(GameCatalog.freeFire),
                                ),
                              ),

                              // Area Sentuh 3: Roblox
                              Positioned(
                                left: gridWidth * 0.083,
                                top: gridHeight * 0.577,
                                width: gridWidth * 0.332,
                                height: gridHeight * 0.339,
                                child: GestureDetector(
                                  key: const ValueKey('game_card_roblox'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      _openGameTopUp(GameCatalog.roblox),
                                ),
                              ),

                              // Area Sentuh 4: PUBG Mobile
                              Positioned(
                                left: gridWidth * 0.564,
                                top: gridHeight * 0.579,
                                width: gridWidth * 0.334,
                                height: gridHeight * 0.337,
                                child: GestureDetector(
                                  key: const ValueKey('game_card_pubg'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openGameTopUp(GameCatalog.pubg),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerItem(String assetPath, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 309,
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            assetPath,
            width: 309,
            height: 100,
            fit: BoxFit.fill,
          ),
        ),
      ),
    );
  }
}
