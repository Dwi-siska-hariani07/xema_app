import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';
import 'buy_gold_screen.dart';
import 'sell_gold_screen.dart';
import 'core/gold_service.dart';
import 'core/wallet_service.dart';

class GoldScreen extends StatefulWidget {
  const GoldScreen({super.key});

  @override
  State<GoldScreen> createState() => _GoldScreenState();
}

class _GoldScreenState extends State<GoldScreen> {
  GoldSummary? _summary;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final summary = await GoldSummary.load();
      if (mounted) setState(() => _summary = summary);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is StateError
            ? error.message
            : 'Gagal memuat saldo emas. Periksa koneksi.');
      }
    }
  }

  Future<void> _openOrder(bool buy) async {
    final order = GoldOrder(buy: buy, summary: _summary!);
    void refresh(double grams, double rupiah) {
      if (mounted) setState(() => _summary = order.updated!);
    }

    await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => buy
              ? BuyGoldScreen(order: order, onBuySuccess: refresh)
              : SellGoldScreen(order: order, onSellSuccess: refresh),
        ));
    if (mounted) await _load();
  }

  // Format angka ke format rupiah
  String _formatRupiah(num number) {
    final str = number.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  // Ikon 4 Balok Kuning Emas di Pojok Kanan Atas
  Widget _buildStaircaseChartIcon() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSingleBar(height: 12),
        const SizedBox(width: 3),
        _buildSingleBar(height: 24),
        const SizedBox(width: 3),
        _buildSingleBar(height: 36),
      ],
    );
  }

  Widget _buildSingleBar({required double height}) {
    return Container(
      width: 11,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFFD900),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('INVESTASI EMAS')),
        body: Center(
            child: _error == null
                ? const CircularProgressIndicator()
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!),
                    TextButton(
                        onPressed: () {
                          setState(() => _error = null);
                          _load();
                        },
                        child: const Text('Coba lagi')),
                  ])),
      );
    }
    return ValueListenableBuilder<double>(
      valueListenable: WalletService.goldGramsNotifier,
      builder: (_, grams, child) => _portfolio(summary, grams),
    );
  }

  Widget _portfolio(GoldSummary summary, double grams) {
    final currentValue = grams * summary.sellPrice;
    final cost = summary.cost;
    final profit = currentValue.round() - (cost ?? 0);
    final percent = cost == null || cost == 0 ? 0.0 : profit * 100 / cost;
    final sign = profit < 0 ? '-' : '+';
    final performance = cost == null
        ? 'Modal belum tersedia'
        : '$sign ${_formatRupiah(profit.abs())} (${percent.toStringAsFixed(2).replaceAll('.', ',')}%)';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 1. HEADER (Tinggi 90px, Seamless dari Status Bar y=0, Warna #D373FC)
          Container(
            width: double.infinity,
            height: 68 + MediaQuery.paddingOf(context).top,
            color: const Color(0xFFD373FC),
            padding: EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top, left: 12, right: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () {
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
                  child: const Icon(
                    Icons.arrow_back,
                    color: Color(0xFF52086B),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'INVESTASI EMAS',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF52086B),
                    letterSpacing: 0.5,
                  ),
                ),
                const Spacer(),
                _buildStaircaseChartIcon(),
              ],
            ),
          ),

          // 2. KONTEN BODY (Bisa di-scroll, bebas overflow)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- KARTU TABUNGAN EMAS ANDA ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 17),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3D8FF),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tabungan Emas Anda',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${grams.toStringAsFixed(4).replaceAll('.', ',')} Gram',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            style: GoogleFonts.robotoSlab(
                              fontSize: 15,
                              color: const Color(0xFF1E1E1E),
                            ),
                            children: [
                              const TextSpan(text: 'Nilai Saat Ini: '),
                              TextSpan(
                                text: _formatRupiah(currentValue),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Badge Keuntungan Pill (#CA31FF dengan border putih 1px)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCA31FF),
                            borderRadius: BorderRadius.circular(15.5),
                            border: Border.all(color: Colors.white, width: 1.2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x26000000),
                                blurRadius: 6,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            performance,
                            style: GoogleFonts.robotoSlab(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 13),

                  // --- SECTION: HARGA EMAS HARI INI ---
                  Text(
                    'Harga Emas Hari Ini',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2 Kartu Berdampingan (Jual & Beli)
                  Row(
                    children: [
                      // Kartu Kiri: Jual ke Aplikasi
                      Expanded(
                        child: Container(
                          height: 84,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3D8FF),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x15000000),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Jual',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                'ke Aplikasi',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_formatRupiah(summary.sellPrice)}/gr',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Kartu Kanan: Beli dari Aplikasi
                      Expanded(
                        child: Container(
                          height: 84,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3D8FF),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x15000000),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Beli dari',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                'Aplikasi',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_formatRupiah(summary.buyPrice)}/gr',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // 2 Tombol Aksi: JUAL & BELI
                  Row(
                    children: [
                      // Tombol JUAL
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF570374),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 4,
                            ),
                            onPressed: () => _openOrder(false),
                            child: Text(
                              'JUAL',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Tombol BELI
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF570374),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 4,
                            ),
                            onPressed: () => _openOrder(true),
                            child: Text(
                              'BELI',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 42),

                  // --- GARIS PEMISAH / DIVIDER ---
                  Container(
                    height: 1.5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x15000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // --- SECTION: RINGKASAN KINERJA ---
                  Text(
                    'Ringkasan Kinerja',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Harga Rata-rata Beli',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 14,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                      ),
                      Text(
                        cost == null || grams == 0
                            ? '-'
                            : '${_formatRupiah(cost / grams)} / gr',
                        style: GoogleFonts.robotoSlab(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Total Modal Diinvestasikan',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 14,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                      ),
                      Text(
                        cost == null ? '-' : _formatRupiah(cost),
                        style: GoogleFonts.robotoSlab(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
