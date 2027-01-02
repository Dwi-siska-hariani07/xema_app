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
    final topPadding = MediaQuery.of(context).padding.top;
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
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // 1. Header Ungu Iris bersih setara Beli Emas
                  Container(
                    width: double.infinity,
                    height: 215 + topPadding,
                    color: const Color(0xFFAD84D4),
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Positioned(
                          top: topPadding + 14,
                          right: 20,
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
                                  backgroundColor: const Color(0xFF6B3FA0),
                                ),
                              );
                            },
                            child: AppIcons.buildImageOrIcon(
                              AppIcons.icShareBukti,
                              width: 30,
                              height: 32,
                              fallbackIcon: Icons.share_outlined,
                              fallbackColor: const Color(0xFFF7F3FC),
                            ),
                          ),
                        ),
                        Positioned(
                          top: topPadding + 24,
                          child: Image.asset(
                            'assets/images/img_bukti_transaksi_popper.png',
                            width: 112,
                            height: 100,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.celebration,
                              color: Colors.white,
                              size: 68,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Kartu Struk Bukti Transaksi proporsional setara Beli Emas
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 152 + topPadding, 20, 20),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F3FC),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF9867C5).withValues(alpha: 0.45),
                            blurRadius: 24,
                            spreadRadius: 2,
                            offset: const Offset(0, 8),
                          ),
                          BoxShadow(
                            color:
                                const Color(0xFF9867C5).withValues(alpha: 0.20),
                            blurRadius: 8,
                            spreadRadius: 0,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcons.buildImageOrIcon(
                              AppIcons.icReceiptCheck,
                              width: 67,
                              height: 67,
                              fallbackIcon: Icons.check_circle,
                              fallbackColor: const Color(0xFF9867C5),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Bukti Transaksi',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.rasa(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Bagian 1: Data Transaksi
                            _buildReceiptRow(
                              'Nomor Referensi',
                              refNo,
                              isNumber: true,
                            ),
                            const SizedBox(height: 8),
                            _buildReceiptRow(
                              'Tanggal Transaksi',
                              timeStr,
                              isNumber: true,
                            ),
                            const SizedBox(height: 8),
                            _buildReceiptRow(
                              'Sumber Dana (XEMA):',
                              '${WalletService.displayUserName}\n${WalletService.maskedUserPhone}',
                              isSender: true,
                            ),

                            const SizedBox(height: 14),
                            const Divider(
                              color: Color(0x40000000),
                              height: 1,
                              thickness: 1,
                            ),
                            const SizedBox(height: 12),

                            // Bagian 2: SUKSES!
                            Text(
                              'SUKSES!',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.robotoSlab(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF9867C5),
                                shadows: [
                                  Shadow(
                                    color: const Color(0xFF9867C5)
                                        .withValues(alpha: 0.38),
                                    blurRadius: 12,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),

                            _buildReceiptRow(
                              'Nomor Tujuan',
                              displayPhone,
                              isNumber: true,
                            ),
                            const SizedBox(height: 8),
                            _buildReceiptRow(
                              'Penerima',
                              displayRecipient,
                            ),

                            const SizedBox(height: 14),
                            const Divider(
                              color: Color(0x40000000),
                              height: 1,
                              thickness: 1,
                            ),
                            const SizedBox(height: 12),

                            // Bagian 3: Keterangan & Biaya Admin
                            _buildReceiptRow(
                              'Keterangan: Top Up $merchantName',
                              'Rp $displayNominal',
                              isNumber: true,
                              labelFlex: 6,
                              valueFlex: 4,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Biaya Admin',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  adminFeeLabel,
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: adminFee == 0
                                        ? const Color(0xFFC62828)
                                        : Colors.black,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),
                            const Divider(
                              color: Color(0x40000000),
                              height: 1,
                              thickness: 1,
                            ),
                            const SizedBox(height: 14),

                            // Bagian 4: TOTAL
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'TOTAL',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                Flexible(
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Rp ',
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                        TextSpan(
                                          text: totalFormatted,
                                          style: GoogleFonts.poppins(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                    textAlign: TextAlign.right,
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
            ),
          ),

          // 3. Tombol "OK" seragam dengan layar Beli Emas
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Container(
                width: double.infinity,
                height: 49,
                decoration: BoxDecoration(
                  color: const Color(0xFF9867C5),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.black, width: 1.0),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BerandaScreen(),
                        ),
                        (route) => false,
                      );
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
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(
    String label,
    String value, {
    bool isNumber = false,
    bool isSender = false,
    int labelFlex = 5,
    int valueFlex = 5,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          flex: labelFlex,
          child: Text(
            label,
            style: GoogleFonts.robotoSlab(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          flex: valueFlex,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: isNumber
                ? GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    height: 1.35,
                  )
                : isSender
                    ? GoogleFonts.robotoSlab(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                        height: 1.45,
                      )
                    : GoogleFonts.robotoSlab(
                        fontSize: 14,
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
