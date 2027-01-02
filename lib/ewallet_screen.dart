import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ewallet_dana_input_screen.dart';

class EwalletItem {
  final String name;
  final String iconPath;
  final int minDigits;
  final int maxDigits;

  const EwalletItem({
    required this.name,
    required this.iconPath,
    this.minDigits = 10,
    this.maxDigits = 13,
  });
}

class EwalletScreen extends StatefulWidget {
  const EwalletScreen({super.key});

  @override
  State<EwalletScreen> createState() => _EwalletScreenState();
}

class _EwalletScreenState extends State<EwalletScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedWallet;

  // Daftar lengkap E-Wallet resmi Figma beserta batas jumlah digit nomor
  final List<EwalletItem> _allWallets = const [
    EwalletItem(
      name: 'DANA',
      iconPath: 'assets/images/ewallet_dana_icon.png',
      minDigits: 10,
      maxDigits: 13,
    ),
    EwalletItem(
      name: 'GoPay',
      iconPath: 'assets/images/ewallet_gopay_icon.png',
      minDigits: 10,
      maxDigits: 13,
    ),
    EwalletItem(
      name: 'ShopeePay',
      iconPath: 'assets/images/ewallet_shopee_icon.png',
      minDigits: 10,
      maxDigits: 13,
    ),
    EwalletItem(
      name: 'Xema',
      iconPath: 'assets/images/ewallet_xema_icon.png',
      minDigits: 10,
      maxDigits: 13,
    ),
  ];

  List<EwalletItem> get _filteredWallets {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return _allWallets;
    }
    return _allWallets
        .where((item) => item.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final filtered = _filteredWallets;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            width: 393,
            height: 852,
            child: Column(
              children: [
                // 1. HEADER UNGU IRIS (Teks & ikon putih kontras + selaras Beranda/Menu)
                Container(
                  width: 393,
                  height: 110,
                  color: const Color(0xFF9867C5),
                  padding: const EdgeInsets.only(top: 45, left: 16, right: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: const Icon(
                              Icons.arrow_back,
                              size: 26,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            'E-Wallet',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 28,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),

                // 2. SEARCH BAR FIGMA ("Cari E-Wallet") dengan Keyboard Standar HP Light
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4D4D4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          size: 22,
                          color: Color(0xFF333333),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            keyboardType: TextInputType.text,
                            keyboardAppearance: Brightness.light,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => setState(() {}),
                            style: GoogleFonts.pochaevsk(
                              fontSize: 13.5,
                              color: const Color(0xFF1E1E1E),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari E-Wallet',
                              hintStyle: GoogleFonts.pochaevsk(
                                fontSize: 13.5,
                                color: const Color(0xFF555555),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () =>
                                setState(() => _searchController.clear()),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF555555),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // 3. DAFTAR E-WALLET (Asli tanpa teks tambahan)
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 64,
                                color: Color(0xFF9E9E9E),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'E-Wallet tidak ditemukan',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF333333),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Coba kata kunci lain atau periksa ejaan',
                                style: GoogleFonts.pochaevsk(
                                  fontSize: 12.5,
                                  color: const Color(0xFF777777),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.zero,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final wallet = filtered[index];
                            final isSelected = _selectedWallet == wallet.name;

                            return InkWell(
                              onTap: () async {
                                FocusScope.of(context).unfocus();
                                setState(() {
                                  _selectedWallet = wallet.name;
                                });
                                await Future.delayed(
                                  const Duration(milliseconds: 180),
                                );
                                if (!context.mounted) return;
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => EwalletDanaInputScreen(
                                      merchantName: wallet.name,
                                      merchantIconPath: wallet.iconPath,
                                      minDigits: wallet.minDigits,
                                      maxDigits: wallet.maxDigits,
                                    ),
                                  ),
                                );
                                if (mounted) {
                                  setState(() {
                                    _selectedWallet = null;
                                  });
                                }
                              },
                              child: Container(
                                height: 60,
                                width: 393,
                                color: isSelected
                                    ? const Color(0xFFE8E8E8)
                                    : Colors.transparent,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 22),
                                child: Row(
                                  children: [
                                    Image.asset(
                                      wallet.iconPath,
                                      width: 38,
                                      height: 38,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.high,
                                    ),
                                    const SizedBox(width: 16),
                                    Text(
                                      wallet.name,
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1E1E1E),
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
          ),
        ),
      ),
    );
  }
}
