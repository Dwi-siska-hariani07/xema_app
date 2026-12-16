import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'wallet_service.dart';

/// Layar Menunggu Pembayaran Virtual Account Bank / E-Wallet.
/// Memantau status transaksi di backend secara berkala hingga pembayaran selesai.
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
  final int? initialTransactionId;
  final Future<String?> Function(int transactionId)? statusChecker;
  final String? initialOrderId;
  final String? initialReferenceNo;
  final Future<PlnStatusResult?> Function(String orderId)? plnStatusChecker;
  final Widget Function(BuildContext context, PlnStatusResult? settledResult)?
      settledReceiptBuilder;
  final ValueChanged<PlnStatusResult?>? onPlnSettled;
  final Duration pollInterval;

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
    this.initialTransactionId,
    this.statusChecker,
    this.initialOrderId,
    this.initialReferenceNo,
    this.plnStatusChecker,
    this.settledReceiptBuilder,
    this.onPlnSettled,
    this.pollInterval = const Duration(seconds: 3),
  });

  @override
  State<BankPaymentInstructionScreen> createState() =>
      _BankPaymentInstructionScreenState();
}

class _BankPaymentInstructionScreenState
    extends State<BankPaymentInstructionScreen> {
  int _remainingSeconds = 15 * 60; // Batas waktu pembayaran 15 menit
  Timer? _timer;
  Timer? _pollTimer;
  bool _isLoadingGateway = true;
  bool _isPolling = false;
  bool _isSettled = false;
  int? _transactionId;
  String _vaNumber = '';
  String _paymentRef = '';

  static const Set<String> _ewalletChannels = {
    'gopay',
    'dana',
    'ovo',
    'shopeepay',
  };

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

  bool get _isEwallet =>
      _ewalletChannels.contains(widget.channelCode.toLowerCase());

  @override
  void initState() {
    super.initState();
    _vaNumber = _generateVirtualAccount(
      widget.channelCode,
      widget.targetNumber,
    );
    _paymentRef = _generateEwalletReference(
      widget.channelCode,
      widget.targetNumber,
    );
    _startCountdown();
    _initGatewayTransaction();
  }

  String _generateEwalletReference(String channel, String target) {
    final cleanTarget = target.replaceAll(RegExp(r'[^0-9]'), '');
    final suffix = cleanTarget.length >= 6
        ? cleanTarget.substring(cleanTarget.length - 6)
        : cleanTarget.padLeft(6, '0');
    return 'XM-${channel.toUpperCase()}-$suffix';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pollTimer?.cancel();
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
        _pollTimer?.cancel();
      }
    });
  }

  Future<void> _initGatewayTransaction() async {
    if (widget.initialOrderId != null) {
      setState(() {
        if (widget.initialReferenceNo != null &&
            widget.initialReferenceNo!.isNotEmpty) {
          _paymentRef = widget.initialReferenceNo!;
        } else {
          _paymentRef = widget.initialOrderId!;
        }
        _isLoadingGateway = false;
      });
      _startPolling();
      return;
    }

    if (widget.initialTransactionId != null) {
      setState(() {
        _transactionId = widget.initialTransactionId;
        _isLoadingGateway = false;
      });
      _startPolling();
      return;
    }

    final result = await ApiService.submitTransaction(
      type: widget.transactionType,
      title: '${widget.title} (${widget.paymentMethodLabel})',
      targetNumber: widget.targetNumber,
      provider: widget.providerName,
      paymentMethod: widget.paymentMethodLabel,
      amount: widget.baseAmount,
      adminFee: widget.adminFee,
      metadata: {
        if (!_isEwallet) 'virtual_account': _vaNumber.replaceAll(' ', ''),
        'channel': widget.channelCode,
        'await_payment': true,
      },
    );

    if (!mounted) return;
    final tx = result?['transaction'] as Map<String, dynamic>?;
    final serverMeta = tx?['metadata'];
    String? serverVa;
    if (serverMeta is Map && serverMeta['virtual_account'] != null) {
      serverVa = serverMeta['virtual_account'].toString().trim();
    }
    final serverRef = tx?['reference_no']?.toString().trim();

    setState(() {
      _isLoadingGateway = false;
      _transactionId = (tx?['id'] as num?)?.toInt();
      if (serverVa != null && serverVa.isNotEmpty) {
        _vaNumber = serverVa;
      }
      if (serverRef != null && serverRef.isNotEmpty) {
        _paymentRef = serverRef;
      }
    });

    if (_transactionId != null) {
      _startPolling();
    }
  }

  bool get _hasActiveOrder =>
      _transactionId != null || widget.initialOrderId != null;

  void _startPolling() {
    if (_isSettled || !_hasActiveOrder) return;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      widget.pollInterval,
      (_) => _checkPaymentStatus(),
    );
  }

  Future<void> _checkPaymentStatus() async {
    if (!mounted ||
        _isSettled ||
        _isPolling ||
        !_hasActiveOrder ||
        _remainingSeconds <= 0) {
      return;
    }

    _isPolling = true;
    try {
      if (widget.initialOrderId != null) {
        final plnRes = await (widget.plnStatusChecker
                ?.call(widget.initialOrderId!) ??
            ApiService.plnTransactionStatus(widget.initialOrderId!));
        if (!mounted || _isSettled || plnRes == null) return;
        if (plnRes.status == 'SUCCESS') {
          await _completePayment(plnResult: plnRes);
        } else if (plnRes.status == 'FAILED' || plnRes.status == 'EXPIRED') {
          _pollTimer?.cancel();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Pembayaran PLN dibatalkan atau kadaluarsa.',
                style: GoogleFonts.poppins(fontSize: 13),
              ),
              backgroundColor: const Color(0xFFC62828),
            ),
          );
        }
        return;
      }

      final status = await (widget.statusChecker?.call(_transactionId!) ??
          ApiService.fetchTransactionStatus(_transactionId!));
      if (!mounted || _isSettled) return;

      if (status == 'success') {
        await _completePayment();
      } else if (status == 'failed') {
        _pollTimer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pembayaran dibatalkan atau kadaluarsa.',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      }
    } finally {
      _isPolling = false;
    }
  }

  Future<void> _completePayment({PlnStatusResult? plnResult}) async {
    if (_isSettled) return;
    _isSettled = true;
    _timer?.cancel();
    _pollTimer?.cancel();

    widget.onPlnSettled?.call(plnResult);

    if (ApiService.authToken != null) {
      await ApiService.fetchTransactions();
    } else {
      WalletService.recordLocalTransactionOnly(
        title:
            '${widget.title}\n${widget.targetNumber} (${widget.paymentMethodLabel})',
        totalAmount: widget.baseAmount + widget.adminFee,
      );
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: widget.settledReceiptBuilder != null
            ? (ctx) => widget.settledReceiptBuilder!(ctx, plnResult)
            : widget.successReceiptBuilder,
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final total = widget.baseAmount + widget.adminFee;
    final formattedTotal = 'Rp ${WalletService.formatRupiah(total)}';
    final codeTitle =
        _isEwallet ? 'ID Pembayaran / Referensi' : 'Nomor Virtual Account';
    final copyLabel =
        _isEwallet ? 'ID Pembayaran' : 'Nomor Virtual Account';
    final displayCode = _isEwallet ? _paymentRef : _vaNumber;
    final paymentSteps = _isEwallet
        ? '1. Permintaan tagihan sebesar $formattedTotal telah diteruskan ke akun ${widget.paymentMethodLabel} Anda.\n'
            '2. Buka notifikasi atau menu Tagihan di aplikasi ${widget.paymentMethodLabel}.\n'
            '3. Pastikan ID Pembayaran $displayCode dan nominal sudah sesuai, lalu konfirmasi dengan PIN Anda.\n'
            '4. Halaman ini akan otomatis diperbarui setelah pembayaran disetujui.'
        : '1. Buka aplikasi Mobile Banking atau ATM ${widget.paymentMethodLabel}.\n'
            '2. Pilih menu Transfer → Virtual Account / Pembayaran.\n'
            '3. Masukkan kode $_vaNumber lalu pastikan nominal $formattedTotal.\n'
            '4. Selesaikan pembayaran. Status transaksi akan otomatis diperbarui setelah terverifikasi.';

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
          'Menunggu Pembayaran',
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
                      _isEwallet ? 'E-Wallet' : 'Transfer Bank',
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
                    codeTitle,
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
                            displayCode,
                            style: GoogleFonts.robotoSlab(
                              fontSize: _isEwallet ? 16 : 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1C0823),
                              letterSpacing: _isEwallet ? 0.4 : 1.1,
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _copyCode(
                            copyLabel,
                            _isEwallet
                                ? displayCode
                                : displayCode.replaceAll(' ', ''),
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
                  if (_isLoadingGateway) ...[
                    const SizedBox(height: 14),
                    const LinearProgressIndicator(color: Color(0xFFCA31FF)),
                  ],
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
                    paymentSteps,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      height: 1.55,
                      color: const Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFCA31FF),
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40CA31FF),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _remainingSeconds > 0
                        ? 'Menunggu Pembayaran'
                        : 'Pembayaran Kadaluarsa',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _hasActiveOrder
                  ? 'Halaman ini akan otomatis beralih setelah pembayaran terkonfirmasi oleh sistem.'
                  : (!_isLoadingGateway
                      ? 'Menunggu koneksi server untuk memverifikasi status pembayaran.'
                      : 'Menyiapkan kode pembayaran...'),
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
