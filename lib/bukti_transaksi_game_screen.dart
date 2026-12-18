import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/game_catalog.dart';
import 'core/wallet_service.dart';

class BuktiTransaksiGameScreen extends StatelessWidget {
  final String gameTitle;
  final String packageName;
  final String targetAccount;
  final String? nickname;
  final String paymentMethod;
  final String adminFeeLabel;
  final String totalAmount;
  final String? transactionDate;
  final String? transactionId;
  final String? orderId;
  final String? userName;
  final String? userPhone;

  const BuktiTransaksiGameScreen({
    super.key,
    this.gameTitle = 'Mobile Legends: Bang Bang',
    this.packageName = '70 Diamonds',
    this.targetAccount = '-',
    this.nickname,
    this.paymentMethod = 'Saldo Xema Wallet',
    this.adminFeeLabel = 'Gratis',
    this.totalAmount = 'Rp 33.000',
    this.transactionDate,
    this.transactionId,
    this.orderId,
    this.userName,
    this.userPhone,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final resolvedDate =
        transactionDate ?? GameCatalog.formatTransactionDate(now);
    final resolvedGame = GameCatalog.fromGameName(gameTitle);
    final resolvedTxId =
        transactionId ?? GameCatalog.generateTransactionId(resolvedGame, now);
    final resolvedOrderId =
        orderId ?? GameCatalog.generateOrderId(resolvedGame, now);
    final resolvedBuyerName = userName ?? WalletService.displayUserName;
    final resolvedBuyerPhone = userPhone ?? WalletService.maskedUserPhone;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        bottom: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      // ========================================================
                      // 1. HEADER ATAS WARNA UNGU PERSIS FIGMA
                      // ========================================================
                      Container(
                        width: double.infinity,
                        color: const Color(0xFFD373FC),
                        child: SafeArea(
                          bottom: false,
                          child: Stack(
                            children: [
                              Image.asset(
                                'assets/images/receipt_top_header.png',
                                width: double.infinity,
                                fit: BoxFit.fitWidth,
                              ),
                              Positioned(
                                right: 8,
                                top: 4,
                                width: 52,
                                height: 52,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () async {
                                    final receiptText = [
                                      'BUKTI TRANSAKSI XEMA GAME',
                                      'Status: SUKSES',
                                      'Tanggal: $resolvedDate',
                                      'ID Transaksi: $resolvedTxId',
                                      'Order ID: $resolvedOrderId',
                                      'Game: $gameTitle',
                                      'Item: $packageName',
                                      'Akun Tujuan: $targetAccount${nickname != null && nickname!.isNotEmpty ? ' ($nickname)' : ''}',
                                      'Metode Bayar: $paymentMethod',
                                      'Biaya Admin: $adminFeeLabel',
                                      'Total: $totalAmount',
                                    ].join('\n');
                                    await Clipboard.setData(
                                      ClipboardData(text: receiptText),
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Rincian bukti transaksi disalin ke clipboard.',
                                          style: GoogleFonts.robotoSlab(),
                                        ),
                                        backgroundColor:
                                            const Color(0xFF772096),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ========================================================
                      // 2. KARTU BUKTI TRANSAKSI & TOMBOL OK
                      // ========================================================
                      Expanded(
                        child: Transform.translate(
                          offset: const Offset(0, -22),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6E1FF),
                                      borderRadius: BorderRadius.circular(26),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x1F000000),
                                          blurRadius: 16,
                                          offset: Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    padding: const EdgeInsets.fromLTRB(
                                        22, 22, 22, 22),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        // 2A. Header Kartu
                                        Column(
                                          children: [
                                            Container(
                                              width: 58,
                                              height: 58,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFFCA31FF),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.check,
                                                color: Colors.white,
                                                size: 36,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              'Bukti Transaksi',
                                              style: GoogleFonts.robotoSlab(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 12),

                                        // 2B. Tanggal & Metode Pembayaran
                                        Column(
                                          children: [
                                            _buildInfoRow(
                                              'Tanggal Transaksi',
                                              resolvedDate,
                                            ),
                                            const SizedBox(height: 10),
                                            _buildInfoRow(
                                              'Metode Pembayaran\n($paymentMethod):',
                                              '$resolvedBuyerName\n$resolvedBuyerPhone',
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 12),
                                        const Divider(
                                          height: 1,
                                          thickness: 1,
                                          color: Color(0xFFD1C0D9),
                                        ),
                                        const SizedBox(height: 10),

                                        // 2C. Teks SUKSES!
                                        Text(
                                          'SUKSES!',
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFFCA31FF),
                                            letterSpacing: 0.5,
                                          ),
                                        ),

                                        const SizedBox(height: 10),

                                        // 2D. ID Transaksi & Order ID
                                        Column(
                                          children: [
                                            _buildInfoRow(
                                                'ID Transaksi:', resolvedTxId),
                                            const SizedBox(height: 8),
                                            _buildInfoRow(
                                                'Order ID:', resolvedOrderId),
                                          ],
                                        ),

                                        const SizedBox(height: 12),
                                        const Divider(
                                          height: 1,
                                          thickness: 1,
                                          color: Color(0xFFD1C0D9),
                                        ),
                                        const SizedBox(height: 10),

                                        // 2E. Rincian Game, Paket, Akun & Admin
                                        Column(
                                          children: [
                                            _buildInfoRow('Game', gameTitle),
                                            const SizedBox(height: 6),
                                            _buildInfoRow(
                                                'Item Paket', packageName),
                                            const SizedBox(height: 6),
                                            _buildInfoRow(
                                              'Tujuan',
                                              nickname != null &&
                                                      nickname!.isNotEmpty
                                                  ? '$targetAccount\n($nickname)'
                                                  : targetAccount,
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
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
                                                    color: adminFeeLabel ==
                                                            'Gratis'
                                                        ? const Color(
                                                            0xFF2E7D32)
                                                        : Colors.black,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 12),
                                        const Divider(
                                          height: 1,
                                          thickness: 1,
                                          color: Color(0xFFD1C0D9),
                                        ),
                                        const SizedBox(height: 10),

                                        // 2F. TOTAL
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'TOTAL',
                                              style: GoogleFonts.robotoSlab(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                            Text(
                                              totalAmount,
                                              style: GoogleFonts.robotoSlab(
                                                fontSize: 22,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // ========================================================
                                // 3. TOMBOL "OK"
                                // ========================================================
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.popUntil(
                                          context, (route) => route.isFirst);
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFCA31FF),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: const BorderSide(
                                          color: Color(0xFF140519),
                                          width: 1.5,
                                        ),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: Text(
                                      'OK',
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 5,
          child: Text(
            label,
            style: GoogleFonts.robotoSlab(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.robotoSlab(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}
