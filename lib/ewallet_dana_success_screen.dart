import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'beranda_screen.dart';
import 'core/app_icons.dart';
import 'core/wallet_service.dart';

class EwalletDanaSuccessScreen extends StatelessWidget {
  final String phoneNumber;
  final String nominal;
  final String merchantName;
  final String merchantIconPath;
  final int adminFee;
  final String recipientName;
  final String referenceNumber;

  const EwalletDanaSuccessScreen({
    super.key,
    required this.phoneNumber,
    required this.nominal,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.adminFee = 500,
    this.recipientName = '',
    this.referenceNumber = '',
  });

  String _formattedDateTime() {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return '${now.day} ${months[now.month - 1]} ${now.year}  $hh:$mm WIB';
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final displayPhone = phoneNumber.isNotEmpty ? phoneNumber : '085189898989';
    final displayNominal = nominal.isNotEmpty ? nominal : '200.000';
    final baseAmount =
        int.tryParse(displayNominal.replaceAll(RegExp(r'[^0-9]'), '')) ?? 200000;
    final totalAmount = baseAmount + adminFee;
    final adminFeeLabel =
        adminFee == 0 ? 'Gratis' : 'Rp ${WalletService.formatRupiah(adminFee)}';
    final totalFormatted = WalletService.formatRupiah(totalAmount);
    final refNo = referenceNumber.isNotEmpty ? referenceNumber : 'XMEW20260001';
    final displayRecipient =
        recipientName.isNotEmpty ? recipientName : 'PENGGUNA $merchantName';
    final timeStr = _formattedDateTime();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.center,
          child: SizedBox(
            width: 393,
            height: 852,
            child: Stack(
              children: [
                // 1. Dome Ungu Atas (Asli Figma)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 240,
                  child: Image.asset(
                    'assets/images/ewallet_d5_top_dome.png',
                    fit: BoxFit.fill,
                  ),
                ),

                // Tombol Share / Salin Struk pada icon asli ewallet_d5_top_dome
                Positioned(
                  top: 32,
                  right: 16,
                  width: 48,
                  height: 48,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final receiptText =
                          'Bukti Transaksi Xema - SUKSES!\n'
                          'ID Transaksi: $refNo\n'
                          'Keterangan: Top Up $merchantName\n'
                          'Nomor Tujuan: $displayPhone\n'
                          'Penerima: $displayRecipient\n'
                          'Nominal: Rp $displayNominal\n'
                          'Biaya Admin: $adminFeeLabel\n'
                          'TOTAL: Rp $totalFormatted\n'
                          'Waktu: $timeStr';
                      Clipboard.setData(ClipboardData(text: receiptText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Bukti transaksi $merchantName disalin ke clipboard.',
                            style: GoogleFonts.poppins(fontSize: 12.5),
                          ),
                          backgroundColor: const Color(0xFF52086B),
                        ),
                      );
                    },
                    child: const SizedBox.expand(),
                  ),
                ),

                // 2. Kartu Struk Bukti Transaksi (Menyatu persis desain Figma ewallet_d5_card)
                Positioned(
                  top: 175,
                  left: 14,
                  right: 14,
                  height: 600,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6E1FF),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFFCA31FF).withValues(alpha: 0.45),
                          blurRadius: 24,
                          spreadRadius: 2,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color:
                              const Color(0xFFCA31FF).withValues(alpha: 0.20),
                          blurRadius: 8,
                          spreadRadius: 0,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const SizedBox(height: 14),
                                AppIcons.buildImageOrIcon(
                                  AppIcons.icReceiptCheck,
                                  width: 60,
                                  height: 60,
                                  fallbackIcon: Icons.check_circle,
                                  fallbackColor: const Color(0xFFCA31FF),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Bukti Transaksi',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.rasa(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Bagian 1: Tanggal Transaksi & Metode Pembayaran
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Column(
                                    children: [
                                      _buildReceiptRow(
                                        'Tanggal Transaksi',
                                        timeStr,
                                        isNumber: true,
                                      ),
                                      const SizedBox(height: 8),
                                      _buildReceiptRow(
                                        'Metode Pembayaran\n(XEMA):',
                                        '${WalletService.displayUserName}\n${WalletService.maskedUserPhone}',
                                        isSender: true,
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 12),
                                const Divider(
                                  color: Color(0xFFD8C7E2),
                                  height: 1,
                                  thickness: 1,
                                ),
                                const SizedBox(height: 10),

                                // Bagian 2: SUKSES! (Warna Ungu Figma #CA31FF dengan glow)
                                Text(
                                  'SUKSES!',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFCA31FF),
                                    shadows: [
                                      Shadow(
                                        color: const Color(0xFFCA31FF)
                                            .withValues(alpha: 0.38),
                                        blurRadius: 12,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),

                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Column(
                                    children: [
                                      _buildReceiptRow(
                                        'ID Transaksi:',
                                        refNo,
                                        isNumber: true,
                                      ),
                                      const SizedBox(height: 6),
                                      _buildReceiptRow(
                                        'Nomor Tujuan:',
                                        displayPhone,
                                        isNumber: true,
                                      ),
                                      const SizedBox(height: 6),
                                      _buildReceiptRow(
                                        'Penerima:',
                                        displayRecipient,
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 12),
                                const Divider(
                                  color: Color(0xFFD8C7E2),
                                  height: 1,
                                  thickness: 1,
                                ),
                                const SizedBox(height: 10),

                                // Bagian 3: Keterangan Top Up & Biaya Admin
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Column(
                                    children: [
                                      _buildReceiptRow(
                                        'Keterangan: Top Up $merchantName',
                                        'Rp $displayNominal',
                                        isNumber: true,
                                      ),
                                      const SizedBox(height: 8),
                                      _buildReceiptRow(
                                        'Biaya Admin',
                                        adminFeeLabel,
                                        isNumber: true,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        ),
                        const Divider(
                          color: Color(0xFFB8A9BF),
                          height: 1.5,
                          thickness: 1.5,
                        ),

                        // Bagian 4: TOTAL (Menyatu di kartu ungu tanpa kotak tambahan)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'TOTAL',
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Rp ',
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                    TextSpan(
                                      text: totalFormatted,
                                      style: GoogleFonts.poppins(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. Tombol "OK" Kembali ke Beranda (Asli Figma)
                Positioned(
                  bottom: 14,
                  left: 14,
                  right: 14,
                  height: 48,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BerandaScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    child: Image.asset(
                      'assets/images/ewallet_d5_ok_btn.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptRow(
    String label,
    String value, {
    bool isNumber = false,
    bool isSender = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.robotoSlab(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: Colors.black,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: isNumber
                ? GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    height: 1.35,
                  )
                : isSender
                    ? GoogleFonts.robotoSlab(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        height: 1.45,
                      )
                    : GoogleFonts.robotoSlab(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        height: 1.35,
                      ),
          ),
        ),
      ],
    );
  }
}
