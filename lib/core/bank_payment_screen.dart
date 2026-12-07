import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'midtrans_webview_screen.dart';
import 'wallet_service.dart';

/// Layar Instruksi Pembayaran Bank Virtual Account / E-Wallet / Midtrans Sandbox.
/// Digunakan saat user memilih metode Transfer Bank atau E-Wallet di menu PPOB.
class BankPaymentInstructionScreen extends StatefulWidget {
  final String transactionType;
  final String title;
  final String targetNumber;
  final String providerName;
  final String paymentMethodLabel;
  final String channelCode;
  final int baseAmount;
  final int adminFee;
  final WidgetBuilder successReceiptBuilder;

  const BankPaymentInstructionScreen({
    super.key,
    required this.transactionType,
    required this.title,
    required this.targetNumber,
    required this.providerName,
    required this.paymentMethodLabel,
    required this.channelCode,
    required this.baseAmount,
    this.adminFee = 1500,
    required this.successReceiptBuilder,
  });

  @override
  State<BankPaymentInstructionScreen> createState() =>
      _BankPaymentInstructionScreenState();
}

class _BankPaymentInstructionScreenState
    extends State<BankPaymentInstructionScreen> {
  int _remainingSeconds = 15 * 60; // Batas waktu pembayaran 15 menit
  Timer? _timer;
  bool _isConfirming = false;
  bool _isLoadingGateway = true;
  String? _gatewayUrl;
  String _vaNumber = '';

  static const Map<String, String> _bankPrefixes = {
    'bca': '8801',
    'mandiri': '8950',
    'bri': '1120',
    'bni': '9881',
    'bsi': '7243',
    'cimb': '2329',
    'permata': '8450',
    'seabank': '7820',
    'gopay': '7001',
    'dana': '3901',
    'ovo': '3935',
    'shopeepay': '1220',
  };

  @override
  void initState() {
    super.initState();
    _vaNumber = _generateVirtualAccount(
      widget.channelCode,
      widget.targetNumber,
    );
    _startCountdown();
    _initGatewayTransaction();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _generateVirtualAccount(String channel, String target) {
    final prefix = _bankPrefixes[channel.toLowerCase()] ?? '8800';
    final cleanTarget = target.replaceAll(RegExp(r'[^0-9]'), '');
    final suffix = cleanTarget.length >= 8
        ? cleanTarget.substring(cleanTarget.length - 8)
        : cleanTarget.padLeft(8, '0');
    final raw = '$prefix$suffix';
    return raw.replaceAllMapped(
      RegExp(r'.{4}'),
      (match) => '${match.group(0)} ',
    ).trim();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _initGatewayTransaction() async {
    final result = await ApiService.submitTransaction(
      type: widget.transactionType,
      title: '${widget.title} (${widget.paymentMethodLabel})',
      targetNumber: widget.targetNumber,
      provider: widget.providerName,
      paymentMethod: widget.paymentMethodLabel,
      amount: widget.baseAmount,
      adminFee: widget.adminFee,
      metadata: {
        'virtual_account': _vaNumber.replaceAll(' ', ''),
        'channel': widget.channelCode,
        'gateway': 'midtrans_sandbox',
      },
    );

    if (!mounted) return;
    setState(() {
      _isLoadingGateway = false;
      final tx = result?['transaction'] as Map<String, dynamic>?;
      _gatewayUrl = tx?['payment_gateway_url']?.toString() ??
          'https://app.sandbox.midtrans.com/snap/v2/vtweb/xema-${widget.channelCode}-${DateTime.now().millisecondsSinceEpoch}';
    });
  }

  String _formatCountdown(int totalSec) {
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _copyCode(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label berhasil disalin: $value',
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        backgroundColor: const Color(0xFF772096),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _confirmPaid() {
    if (_remainingSeconds <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode pembayaran sudah kadaluarsa. Silakan ulangi transaksi.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isConfirming = true);
    WalletService.recordLocalTransactionOnly(
      title: '${widget.title}\n${widget.targetNumber} (${widget.paymentMethodLabel})',
      totalAmount: widget.baseAmount + widget.adminFee,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: widget.successReceiptBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.baseAmount + widget.adminFee;
    final formattedTotal = 'Rp ${WalletService.formatRupiah(total)}';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFD373FC),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF52086B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Kode Pembayaran Bank',
          style: GoogleFonts.robotoSlab(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF52086B),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF52086B), Color(0xFF9C27B0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batas Waktu Pembayaran',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _remainingSeconds > 0
                            ? _formatCountdown(_remainingSeconds)
                            : 'Kadaluarsa',
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _remainingSeconds < 60
                              ? const Color(0xFFFFD54F)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Midtrans Sandbox',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.paymentMethodLabel,
                    style: GoogleFonts.robotoSlab(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1C0823),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.title} · ${widget.targetNumber}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: const Color(0xFF666666),
                    ),
                  ),
                  const Divider(height: 24),
                  Text(
                    'Nomor Virtual Account / Kode Bayar',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF772096),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9F0FD),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFCA31FF),
                        width: 1.4,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            _vaNumber,
                            style: GoogleFonts.robotoSlab(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1C0823),
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _copyCode(
                            'Kode Virtual Account',
                            _vaNumber.replaceAll(' ', ''),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Salin'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFCA31FF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Pembayaran',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF555555),
                        ),
                      ),
                      Text(
                        formattedTotal,
                        style: GoogleFonts.robotoSlab(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF52086B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_isLoadingGateway)
                    const LinearProgressIndicator(color: Color(0xFFCA31FF))
                  else if (_gatewayUrl != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_rounded,
                            color: Color(0xFF2E7D32),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Terhubung ke Midtrans Sandbox:\n$_gatewayUrl',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: const Color(0xFF374151),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: () =>
                                _copyCode('Link Midtrans', _gatewayUrl!),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cara Pembayaran (${widget.paymentMethodLabel})',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1C0823),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '1. Buka aplikasi Mobile Banking / ATM ${widget.paymentMethodLabel}.\n'
                    '2. Pilih menu Transfer → Virtual Account / Pembayaran.\n'
                    '3. Masukkan kode $_vaNumber lalu pastikan nominal $formattedTotal.\n'
                    '4. Selesaikan pembayaran lalu tekan tombol konfirmasi di bawah.',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      height: 1.55,
                      color: const Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (!_isLoadingGateway && _gatewayUrl != null) ...[
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final paid = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MidtransWebViewScreen(
                          paymentUrl: _gatewayUrl!,
                          title: 'Midtrans · ${widget.paymentMethodLabel}',
                        ),
                      ),
                    );
                    if (paid == true && mounted) {
                      _confirmPaid();
                    }
                  },
                  icon: const Icon(Icons.payment_rounded, color: Color(0xFF52086B)),
                  label: Text(
                    'Buka Halaman Checkout Midtrans',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF52086B),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF772096), width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isConfirming ? null : _confirmPaid,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFCA31FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: Text(
                  _isConfirming
                      ? 'Memverifikasi Pembayaran...'
                      : 'Saya Sudah Transfer / Konfirmasi',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
