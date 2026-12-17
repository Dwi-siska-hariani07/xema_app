import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/game_catalog.dart';
import 'core/wallet_service.dart';
import 'top_up_game_user_screen.dart';

class TopUpGameDiamondsScreen extends StatefulWidget {
  final GameCatalogItem? game;
  final String gameName;
  final String gameSubtitle;
  final String gameIcon;

  const TopUpGameDiamondsScreen({
    super.key,
    this.game,
    this.gameName = 'Mobile Legends:',
    this.gameSubtitle = 'Bang Bang',
    this.gameIcon = 'assets/images/game_mlbb.png',
  });

  @override
  State<TopUpGameDiamondsScreen> createState() =>
      _TopUpGameDiamondsScreenState();
}

class _TopUpGameDiamondsScreenState extends State<TopUpGameDiamondsScreen> {
  int? _selectedIndex;

  GameCatalogItem get _resolvedGame =>
      widget.game ?? GameCatalog.fromGameName(widget.gameName);

  void _onPackageSelected(int index) {
    final game = _resolvedGame;
    final package = game.packages[index];

    setState(() {
      _selectedIndex = index;
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TopUpGameUserScreen(
          game: game,
          gameName: game.gameName,
          gameSubtitle: game.gameSubtitle,
          gameIcon: game.gameIcon,
          selectedPackage: package.label,
          selectedPrice: package.formattedPrice,
          selectedPriceAmount: package.price,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = _resolvedGame;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ========================================================
            // 1. TOP BAR / APPBAR ASLI PERSIS FIGMA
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

            // ========================================================
            // 2. KONTEN UTAMA (SCROLLABLE & PROPORSIONAL)
            // ========================================================
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 18),

                    // ========================================================
                    // 2A. ROW INFO GAME (LOGO GAME + KOTAK GELAP JUDUL)
                    // ========================================================
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1F000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                game.gameIcon,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Container(
                              height: 64,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1C0823),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x1F000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    game.gameName,
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    game.gameSubtitle,
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Info Saldo Xema Wallet Aktif
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: ValueListenableBuilder<double>(
                        valueListenable: WalletService.saldoNotifier,
                        builder: (context, saldo, _) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E5FA),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE0B8F5),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.account_balance_wallet_rounded,
                                        size: 18,
                                        color: Color(0xFF772096),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'Saldo Xema Wallet',
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF490B60),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Rp ${WalletService.formatRupiah(saldo)}',
                                    textAlign: TextAlign.right,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF490B60),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ========================================================
                    // 2B. CONTAINER UNGU MUDA "Pilih Item" & GRID NOMINAL
                    // ========================================================
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF0FE),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0A000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pilih ${game.currencyLabel}',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1C0823),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFCA31FF)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Instan',
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF772096),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            itemCount: game.packages.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 1.28,
                            ),
                            itemBuilder: (context, index) {
                              final item = game.packages[index];
                              final isSelected = _selectedIndex == index;

                              return GestureDetector(
                                onTap: () => _onPackageSelected(index),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFFCA31FF)
                                          : Colors.transparent,
                                      width: 1.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14000000),
                                        blurRadius: 6,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      Positioned(
                                        top: 10,
                                        left: 10,
                                        child: _buildItemCurrencyIcon(game),
                                      ),
                                      Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const SizedBox(height: 8),
                                            Text(
                                              item.label,
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.robotoSlab(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item.formattedPrice,
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.robotoSlab(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF490B60),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCurrencyIcon(GameCatalogItem game) {
    if (game.id == 'roblox') {
      return Image.asset(
        'assets/images/robux_icon.png',
        width: 26,
        height: 26,
        fit: BoxFit.contain,
      );
    }
    if (game.id == 'pubg') {
      return Image.asset(
        'assets/images/uc_icon.png',
        width: 30,
        height: 26,
        fit: BoxFit.contain,
      );
    }
    return Image.asset(
      'assets/images/diamond_icon.png',
      width: 25,
      height: 23,
      fit: BoxFit.contain,
    );
  }
}
