import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'core/gold_service.dart';
import 'core/api_service.dart';
import 'core/app_icons.dart';
import 'core/wallet_service.dart';
import 'core/xema_pin_view.dart';

/// Layar Alur Penjualan Emas (JUAL EMAS)
/// Alur mengikuti lima frame Figma:
/// 1. Frame #905:1764 & #954:1777 (investasi jual emas 4 - State Kosong)
/// 2. Frame investasi jual emas 5 (State Terisi + Nominal + Emas Berkurang)
/// 3. Frame investasi jual emas 3 (Layar Konfirmasi Tujuan Pencairan & Detail Transaksi)
/// 4. Frame PIN jual emas (Layar Masukkan 6-digit PIN Transaksi + Keypad Custom)
/// 5. Frame transaksi jual emas (Layar Resi Bukti Transaksi Sukses)
class SellGoldScreen extends StatefulWidget {
  final GoldOrder order;
  double get currentGrams => WalletService.goldGramsNotifier.value;
  double get pricePerGramSell => order.price.toDouble();
  final Function(double gramsSold, double rupiahReceived)? onSellSuccess;

  const SellGoldScreen({
    super.key,
    required this.order,
    this.onSellSuccess,
  });

  @override
  State<SellGoldScreen> createState() => _SellGoldScreenState();
}

class _SellGoldScreenState extends State<SellGoldScreen> {
  final _nominalController = TextEditingController();
  GoldSaleQuote? _quote;
  bool _isQuoting = false;
  bool _isSubmitting = false;
  String? _quoteError;
  String? _confirmationNotice;
  int _currentStep = 0;

  int get _nominal =>
      int.tryParse(_nominalController.text.replaceAll('.', '')) ?? 0;
  int get _units => widget.order.saleUnits(_nominal);
  double get _saldoXema => WalletService.saldo;

  String _formatNumber(num number) =>
      NumberFormat.decimalPattern('id_ID').format(number.round());

  @override
  void dispose() {
    _nominalController.dispose();
    super.dispose();
  }

  String? _validateNominal() {
    if (_nominal <= 0) return 'Masukkan nominal penjualan.';
    if (_nominal < widget.order.minimumSaleRupiah) {
      return 'Minimal jual Rp ${_formatNumber(widget.order.minimumSaleRupiah)}.';
    }
    return widget.order.validateSale(_units);
  }

  void _setAmount(int amount) {
    if (_isQuoting) return;
    FocusScope.of(context).unfocus();
    final text = _formatNumber(amount);
    _nominalController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _quoteError = null);
  }

  Future<void> _confirmAmount({bool priceChanged = false}) async {
    if (_isQuoting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isQuoting = true;
      _quoteError = null;
      _confirmationNotice = null;
    });
    try {
      final previousPrice = widget.order.price;
      await widget.order.refreshSummary();
      if (!mounted) return;
      final error = _validateNominal();
      if (error != null) throw StateError(error);
      var quote = await widget.order.quoteSale(_nominal);
      if (quote.price != widget.order.price) {
        await widget.order.refreshSummary();
        if (!mounted) return;
        final retryError = _validateNominal();
        if (retryError != null) throw StateError(retryError);
        quote = await widget.order.quoteSale(_nominal);
        if (quote.price != widget.order.price) {
          throw StateError('Harga emas sedang berubah. Silakan coba lagi.');
        }
      }
      if (!mounted) return;
      setState(() {
        _quote = quote;
        _confirmationNotice = priceChanged || quote.price != previousPrice
            ? 'Harga berubah. Periksa rincian terbaru dan konfirmasi kembali.'
            : null;
        _currentStep = 1;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _currentStep = 0;
          _quoteError = error is StateError
              ? error.message
              : 'Gagal memuat rincian pencairan. Periksa koneksi dan coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _isQuoting = false);
    }
  }

  Widget _buildHeader(VoidCallback onBack) => Container(
        height: 68 + MediaQuery.paddingOf(context).top,
        color: const Color(0xFFD373FC),
        padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top, left: 8, right: 16),
        child: Row(children: [
          IconButton(
              icon: const Icon(Icons.arrow_back,
                  color: Color(0xFF52086B), size: 26),
              onPressed: onBack),
          Text('JUAL',
              style: GoogleFonts.robotoSlab(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF52086B))),
          const Spacer(),
          _buildStaircaseChartIcon(),
        ]),
      );

  Widget _buildStaircaseChartIcon() => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final height in [12.0, 24.0, 36.0]) ...[
            Container(
                width: 11,
                height: height,
                decoration: BoxDecoration(
                    color: const Color(0xFFFFD900),
                    borderRadius: BorderRadius.circular(3))),
            if (height < 36) const SizedBox(width: 3),
          ],
        ],
      );

  Widget _buildSavingsCard(int price) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 27),
        decoration: BoxDecoration(
            color: const Color(0xFFF3D8FF),
            borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Tabungan Emas Anda',
              style: GoogleFonts.robotoSlab(fontSize: 15)),
          const SizedBox(height: 8),
          Text(
              '${widget.currentGrams.toStringAsFixed(4).replaceAll('.', ',')} Gram',
              style: GoogleFonts.poppins(
                  fontSize: 30, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text.rich(
              TextSpan(style: GoogleFonts.robotoSlab(fontSize: 14), children: [
            const TextSpan(text: 'Nilai Saat Ini: '),
            TextSpan(
                text: 'Rp ${_formatNumber(widget.currentGrams * price)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ])),
        ]),
      );

  Widget _buildQuickChoiceCard(int value) => Material(
        elevation: 3,
        shadowColor: Colors.black26,
        color: const Color(0xFFF3D8FF),
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: _isQuoting ? null : () => _setAmount(value),
          child: Container(
            width: 142,
            height: 60,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: _nominal == value
                    ? Border.all(color: const Color(0xFFCA31FF), width: 2)
                    : null),
            alignment: Alignment.center,
            child: Text('Rp ${_formatNumber(value)}',
                style: GoogleFonts.robotoSlab(
                    fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ),
      );

  // ==========================================
  // STAGE 1: LAYAR KONFIRMASI TUJUAN PENCAIRAN
  // (Figma Frame investasi jual emas 3)
  // ==========================================
  Widget _buildKonfirmasiScreen(GoldSaleQuote quote) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildHeader(() => setState(() => _currentStep = 0)),

            // 2. Konten Scrollable
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSavingsCard(quote.price),
                    if (_confirmationNotice != null) ...[
                      const SizedBox(height: 12),
                      Text(_confirmationNotice!,
                          style: const TextStyle(
                              color: Color(0xFF52086B),
                              fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 10),

                    // Section 2: Tujuan Pencairan
                    Text(
                      'Tujuan Pencairan',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Card Rekening XEMA (#F3D8FF, radius 10)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3D8FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Badge Ikon Ungu (#CA31FF) dengan siluet user
                              Container(
                                width: 54,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFCA31FF),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.person_outline,
                                  color: Colors.black,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Rekening Tujuan (XEMA)',
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Rp ${_formatNumber(_saldoXema)},00',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (WalletService.userPhone.isNotEmpty)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                WalletService.formattedUserPhone,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 46),

                    // Section 3: Detail Transaksi
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3D8FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detail Transaksi',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (quote.amount != _nominal) ...[
                            _buildReceiptRow('Nominal diminta',
                                'Rp ${_formatNumber(_nominal)}'),
                            const SizedBox(height: 6),
                            Text(
                                'Nominal aktual disesuaikan dengan satuan 0,0001 gram.',
                                style: GoogleFonts.robotoSlab(fontSize: 12)),
                            const SizedBox(height: 8),
                          ],
                          _buildReceiptRow('Jumlah Emas',
                              '${quote.grams.toStringAsFixed(4).replaceAll('.', ',')} Gram'),
                          const SizedBox(height: 8),
                          _buildReceiptRow('Harga Jual/gram',
                              'Rp ${_formatNumber(quote.price)}'),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Nominal Penjualan',
                                  style: GoogleFonts.robotoSlab(
                                      fontSize: 13, color: Colors.black87),
                                ),
                              ),
                              Text(
                                'Rp ${_formatNumber(quote.amount)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Biaya Admin',
                                  style: GoogleFonts.robotoSlab(
                                      fontSize: 13, color: Colors.black87),
                                ),
                              ),
                              Text(
                                'Rp ${_formatNumber(quote.adminFee)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                          if (quote.tax > 0)
                            _buildReceiptRow('PPh 22 (0,25%)',
                                'Rp ${_formatNumber(quote.tax)}'),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(color: Colors.black26, height: 1),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Total Diterima',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              Text(
                                'Rp ${_formatNumber(quote.net)}',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. Tombol Konfirmasi Bawah (#CA31FF, Radius 25, Stadium Pill)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFCA31FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    setState(() {
                      _currentStep = 2; // Masuk ke Layar PIN (PIN jual emas)
                    });
                  },
                  child: Text(
                    'Konfirmasi',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinScreen() {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isSubmitting) setState(() => _currentStep = 1);
      },
      child: XemaPinView(
        onBack: () {
          setState(() {
            _currentStep = 1;
          });
        },
        showDigitsInDots: false,
        submitTransaction: (pin) async {
          _isSubmitting = true;
          try {
            await widget.order.submitSale(_quote!, pin);
          } on GoldApiError catch (error) {
            if (error.statusCode == 409 &&
                (error.message.contains('Harga berubah') ||
                    error.message.contains('Total berubah'))) {
              await _confirmAmount(priceChanged: true);
            }
            rethrow;
          } finally {
            _isSubmitting = false;
          }
        },
        onPinSuccess: (_) {
          final receipt = widget.order.receipt!;
          setState(() => _currentStep = 3);
          widget.onSellSuccess?.call(receipt.grams, receipt.net.toDouble());
        },
      ),
    );
  }

  // ==========================================
  // ==========================================
  // STAGE 3: LAYAR BUKTI TRANSAKSI RESI SUKSES
  // (Figma Frame transaksi jual emas #342:607)
  // ==========================================
  Widget _buildReceiptScreen(GoldReceipt receipt) {
    final formattedDate =
        "${DateFormat('d MMM yyyy HH:mm:ss', 'id_ID').format(receipt.time)} WIB";

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: SizedBox(
                width: constraints.maxWidth,
                height: 852, // Standard Figma Canvas height
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // 1. Header Ungu (#D373FC) dengan Party Popper & Share
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 228,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          Container(
                            width: double.infinity,
                            height: 228,
                            color: const Color(0xFFD373FC),
                          ),
                          // Tombol Share di pojok kanan atas
                          Positioned(
                            top: 36,
                            right: 24,
                            child: GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Membagikan Bukti Transaksi...',
                                        style: GoogleFonts.robotoSlab()),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              child: AppIcons.buildImageOrIcon(
                                AppIcons.icShareBukti,
                                width: 30,
                                height: 32,
                                fallbackIcon: Icons.share_outlined,
                                fallbackColor: const Color(0xFFF6E1FF),
                              ),
                            ),
                          ),
                          // Gambar Party Popper otentik dari Figma
                          Positioned(
                            top: 42,
                            child: Image.asset(
                              'assets/images/img_bukti_transaksi_popper.png',
                              width: 115,
                              height: 102,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.celebration,
                                color: Colors.white,
                                size: 70,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 2. Kartu Struk Resi Lavender Otentik Figma (#F6E1FF, radius top 50, Frame #342:607)
                    Positioned(
                      top: 178,
                      left: 21,
                      right: 21,
                      height: 589,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6E1FF),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(50),
                            topRight: Radius.circular(50),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD373FC)
                                  .withValues(alpha: 0.60),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(50),
                            topRight: Radius.circular(50),
                          ),
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 20),

                                // Badge Ceklis Lingkaran Ungu (#CA31FF, size 67x67)
                                Center(
                                  child: AppIcons.buildImageOrIcon(
                                    AppIcons.icReceiptCheck,
                                    width: 67,
                                    height: 67,
                                    fallbackIcon: Icons.check_circle,
                                    fallbackColor: const Color(0xFFCA31FF),
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Judul: Bukti Transaksi (Font Rasa bold 26sp)
                                Center(
                                  child: Text(
                                    'Bukti Transaksi',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.rasa(
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Bagian 1: Data Transaksi
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Column(
                                    children: [
                                      _buildReceiptRow(
                                          'Nomor  Referensi', receipt.reference,
                                          isNumber: true),
                                      const SizedBox(height: 8),
                                      _buildReceiptRow(
                                          'Tanggal Transaksi', formattedDate,
                                          isNumber: true),
                                      const SizedBox(height: 8),
                                      _buildReceiptRow(
                                        'Tujuan Dana (XEMA):',
                                        '${WalletService.displayUserName}\n${WalletService.userPhone.isEmpty ? '' : WalletService.maskedUserPhone}',
                                        isSender: true,
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),
                                // Divider 1 (Figma SVG: M25 425.5H376 stroke black opacity 0.25)
                                const Divider(
                                    color: Color(0x40000000),
                                    height: 1,
                                    thickness: 1),
                                const SizedBox(height: 18),

                                // Bagian 2: Status SUKSES! (Glow ungu otentik, TANPA divider di bawahnya sesuai Figma)
                                Center(
                                  child: Text(
                                    receipt.status == 'success'
                                        ? 'SUKSES!'
                                        : receipt.status.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFCA31FF),
                                      shadows: const [
                                        Shadow(
                                          color: Color(0x40000000),
                                          blurRadius: 15,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 22),

                                // Bagian 3: Rincian Penjualan (Nominal Penjualan & Emas Dijual)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Column(
                                    children: [
                                      _buildReceiptRow(
                                        'Nominal  Penjualan',
                                        'Rp ${_formatNumber(receipt.amount)}',
                                        isNumber: true,
                                        isBoldLabel: true,
                                      ),
                                      const SizedBox(height: 10),
                                      _buildReceiptRow(
                                        'Emas Dijual',
                                        '${receipt.grams.toStringAsFixed(4).replaceAll('.', ',')} Gram',
                                        isNumber: true,
                                        isBoldLabel: true,
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),
                                // Divider 2 (Figma SVG: M25 599.5H376 stroke black opacity 0.25)
                                const Divider(
                                    color: Color(0x40000000),
                                    height: 1,
                                    thickness: 1),
                                const SizedBox(height: 16),

                                // Bagian 4: Harga Jual & Biaya Admin
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Column(
                                    children: [
                                      if (receipt.tax > 0)
                                        _buildReceiptRow('PPh 22 (0,25%)',
                                            'Rp ${_formatNumber(receipt.tax)}'),
                                      _buildReceiptRow(
                                        'Harga Jual/gr',
                                        'Rp ${_formatNumber(receipt.price!)}',
                                        isNumber: true,
                                        isBoldLabel: true,
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              'Biaya Admin',
                                              style: GoogleFonts.robotoSlab(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            receipt.adminFee == 0
                                                ? 'Gratis'
                                                : 'Rp ${_formatNumber(receipt.adminFee)}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(
                                                  0xFFFF383C), // Coral red otentik
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),
                                // Divider 3 (Figma SVG: M25 687.5H376 stroke black opacity 0.25)
                                const Divider(
                                    color: Color(0x40000000),
                                    height: 1,
                                    thickness: 1),
                                const SizedBox(height: 18),

                                // Bagian 5: TOTAL
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'TOTAL',
                                        style: GoogleFonts.robotoSlab(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'Rp ${_formatNumber(receipt.net)}',
                                          textAlign: TextAlign.right,
                                          style: GoogleFonts.poppins(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 3. Tombol OK Bawah (Radius 15, Background #CA31FF, Border hitam 1px)
                    Positioned(
                      top: 784,
                      left: 14,
                      right: 14,
                      height: 49,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFCA31FF),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.black, width: 1.0),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(15),
                            onTap: () {
                              Navigator.pop(context); // Kembali ke GoldScreen
                            },
                            child: Center(
                              child: Text(
                                'OK',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildReceiptRow(
    String label,
    String value, {
    bool isNumber = false,
    bool isSender = false,
    bool isBoldLabel = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.robotoSlab(
              fontSize: isBoldLabel ? 14 : 13,
              fontWeight: isBoldLabel ? FontWeight.bold : FontWeight.normal,
              color: isBoldLabel ? Colors.black : Colors.black87,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: isSender
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value.split('\n')[0],
                      textAlign: TextAlign.right,
                      style: GoogleFonts.robotoSlab(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value.split('\n').length > 1 ? value.split('\n')[1] : '',
                      textAlign: TextAlign.right,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ],
                )
              : Text(
                  value,
                  textAlign: TextAlign.right,
                  style: isNumber
                      ? GoogleFonts.poppins(
                          fontSize: isBoldLabel ? 14 : 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        )
                      : GoogleFonts.robotoSlab(
                          fontSize: isBoldLabel ? 14 : 13,
                          fontWeight:
                              isBoldLabel ? FontWeight.bold : FontWeight.normal,
                          color: Colors.black,
                        ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentStep == 1) {
      return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _currentStep = 0);
          },
          child: _buildKonfirmasiScreen(_quote!));
    }
    if (_currentStep == 2) return _buildPinScreen();
    if (_currentStep == 3) return _buildReceiptScreen(widget.order.receipt!);

    final error = _validateNominal();
    final hasNominal = _nominalController.text.isNotEmpty;
    final gramText = (_units / GoldSaleQuote.unitsPerGram)
        .toStringAsFixed(4)
        .replaceAll('.', ',');
    final price = widget.order.price;
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: Column(children: [
          _buildHeader(() => Navigator.pop(context)),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(17, 24, 17, 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSavingsCard(price),
                    const SizedBox(height: 9),
                    Text('Masukkan Nominal Penjualan',
                        style: GoogleFonts.robotoSlab(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextField(
                      key: const ValueKey('goldSaleNominal'),
                      controller: _nominalController,
                      enabled: !_isQuoting,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => FocusScope.of(context).unfocus(),
                      onChanged: (_) => setState(() => _quoteError = null),
                      inputFormatters: [
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          final digits = newValue.text.replaceAll('.', '');
                          if (digits.isEmpty) return const TextEditingValue();
                          if (!RegExp(r'^\d{1,10}$').hasMatch(digits)) {
                            return oldValue;
                          }
                          final formatted = _formatNumber(int.parse(digits));
                          return TextEditingValue(
                              text: formatted,
                              selection: TextSelection.collapsed(
                                  offset: formatted.length));
                        }),
                      ],
                      style: GoogleFonts.poppins(
                          fontSize: 29, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFAEADAD),
                        prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 12, right: 8),
                            child: Text('Rp',
                                style: GoogleFonts.robotoSlab(
                                    fontSize: 22, color: Colors.black))),
                        prefixIconConstraints:
                            const BoxConstraints(minWidth: 0, minHeight: 0),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Align(
                        alignment: Alignment.centerRight,
                        child: Text.rich(TextSpan(
                            text: 'Emas Berkurang ',
                            style: GoogleFonts.robotoSlab(fontSize: 13),
                            children: [
                              TextSpan(
                                  text: '$gramText Gram',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold))
                            ]))),
                    const SizedBox(height: 6),
                    Text('Pilihan Cepat',
                        style: GoogleFonts.robotoSlab(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 38),
                    ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                        dragDevices: {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                        },
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(children: [
                          for (final value in [
                            100000,
                            300000,
                            500000,
                            1000000,
                            2000000,
                          ]) ...[
                            _buildQuickChoiceCard(value),
                            if (value != 2000000) const SizedBox(width: 8),
                          ],
                        ]),
                      ),
                    ),
                  ]),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Colors.black38))),
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Text('Harga Jual:',
                    style: GoogleFonts.poppins(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Expanded(
                    child: Text('Rp ${_formatNumber(price)}/ gr',
                        textAlign: TextAlign.end,
                        style: GoogleFonts.poppins(
                            fontSize: 17, fontWeight: FontWeight.bold))),
              ]),
              if (_quoteError != null)
                Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_quoteError!,
                        style: const TextStyle(color: Colors.red))),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    hasNominal && error != null
                        ? error
                        : 'Minimal Rp ${_formatNumber(widget.order.minimumSaleRupiah)} | Maksimal 100 gram per hari',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        color: hasNominal && error != null
                            ? Colors.red
                            : Colors.black54)),
              ),
              SizedBox(
                  height: MediaQuery.viewInsetsOf(context).bottom > 0 ? 8 : 76),
              SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFCA31FF),
                        disabledBackgroundColor: const Color(0xFFE0E0E0),
                        shape: const StadiumBorder(),
                        elevation: 0),
                    onPressed: error != null || _isQuoting
                        ? null
                        : () => _confirmAmount(),
                    child: _isQuoting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('Lanjutkan',
                            style: GoogleFonts.robotoSlab(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                  )),
            ]),
          ),
        ]),
      ),
    );
  }
}
