import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../beranda_screen.dart';
import '../ppob_screen.dart';
import 'api_service.dart';
import 'wallet_service.dart';

/// Layar pembayaran Midtrans Sandbox Snap & pemantauan status PLN (PENDING / SUCCESS / FAILED / EXPIRED)
/// dengan skema visual ungu-putih yang identik dengan desain Figma Xema.
class PlnMidtransPaymentScreen extends StatefulWidget {
  final String orderId;
  final String idpel;
  final String customerNameMasked;
  final String tarifDaya;
  final String tipeLayanan;
  final int nominal;
  final int adminBank;
  final int totalBayar;
  final String nomorReferensi;
  final String? snapToken;
  final String? redirectUrl;
  final String periodeTagihan;
  final String totalLembar;
  final String nominalFormatted;
  final String totalFormatted;
  final Future<PlnStatusResult?> Function(String orderId)? statusFetcher;
  final Duration pollInterval;
  final bool redirectToInboxOnSuccess;
  final WidgetBuilder? inboxBuilder;

  const PlnMidtransPaymentScreen({
    super.key,
    required this.orderId,
    required this.idpel,
    required this.customerNameMasked,
    required this.tarifDaya,
    required this.tipeLayanan,
    required this.nominal,
    this.adminBank = 1500,
    required this.totalBayar,
    required this.nomorReferensi,
    this.snapToken,
    this.redirectUrl,
    this.periodeTagihan = 'SEP/26',
    this.totalLembar = '1',
    required this.nominalFormatted,
    required this.totalFormatted,
    this.statusFetcher,
    this.pollInterval = const Duration(seconds: 3),
    this.redirectToInboxOnSuccess = true,
    this.inboxBuilder,
  });

  @override
  State<PlnMidtransPaymentScreen> createState() =>
      _PlnMidtransPaymentScreenState();
}

class _PlnMidtransPaymentScreenState extends State<PlnMidtransPaymentScreen> {
  WebViewController? _webViewController;
  double _loadProgress = 0;
  Timer? _pollTimer;
  bool _isChecking = false;
  bool _isNavigatedToReceipt = false;
  String _currentStatus = 'PENDING';

  bool get _isTagihan => widget.tipeLayanan.toUpperCase() == 'PASCABAYAR';

  @override
  void initState() {
    super.initState();
    _initWebViewIfSupported();
    _pollTimer = Timer.periodic(
      widget.pollInterval,
      (_) => _checkStatus(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _initWebViewIfSupported() {
    final url = widget.redirectUrl;
    if (url == null || url.isEmpty || WebViewPlatform.instance == null) {
      return;
    }

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) {
              setState(() => _loadProgress = progress / 100.0);
            }
          },
          onNavigationRequest: (request) {
            final lower = request.url.toLowerCase();
            if (lower.contains('xema.local/pln/finish') ||
                lower.contains('transaction_status=settlement') ||
                lower.contains('transaction_status=capture') ||
                lower.contains('/finish')) {
              _checkStatus(silent: false);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  Future<void> _checkStatus({bool silent = false}) async {
    if (!mounted || _isNavigatedToReceipt || _isChecking) return;
    if (_currentStatus == 'FAILED' || _currentStatus == 'EXPIRED') return;

    setState(() => _isChecking = true);
    try {
      final result = await (widget.statusFetcher?.call(widget.orderId) ??
          ApiService.plnTransactionStatus(widget.orderId));
      if (!mounted || _isNavigatedToReceipt) return;

      if (result == null) {
        if (!silent) {
          _showPurpleNotice(
            'Status pembayaran masih menunggu konfirmasi. Silakan selesaikan pembayaran di halaman Midtrans Sandbox.',
          );
        }
        return;
      }

      setState(() => _currentStatus = result.status);

      if (result.status == 'SUCCESS') {
        _pollTimer?.cancel();
        _isNavigatedToReceipt = true;

        WalletService.recordLocalTransactionOnly(
          title: _isTagihan
              ? 'Tagihan Listrik PLN\n${widget.idpel}'
              : 'Token Listrik PLN\n${widget.idpel}',
          totalAmount: widget.totalBayar,
          deductWallet: true,
        );
        WalletService.recordPlnBayarLagi(
          idpel: widget.idpel,
          tipeLayanan: widget.tipeLayanan,
          label: _isTagihan
              ? 'PLN Tagihan . ${widget.customerNameMasked}'
              : 'PLN Token . ${widget.customerNameMasked}',
        );
        if (ApiService.authToken != null) {
          await Future.wait([
            ApiService.fetchTransactions(),
            ApiService.fetchNotifications(),
          ]);
        }

        if (!mounted) return;
        if (widget.redirectToInboxOnSuccess) {
          _showPurpleNotice(
            'Pembayaran PLN berhasil terverifikasi! Cek detailnya di Inbox.',
          );
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: widget.inboxBuilder ??
                  (_) => const BerandaScreen(initialTabIndex: 2),
            ),
            (route) => false,
          );
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => BuktiTransaksiScreen(
              meterNumber: widget.idpel,
              customerName: widget.customerNameMasked,
              nominalFormatted: widget.nominalFormatted,
              totalFormatted: widget.totalFormatted,
              isTagihan: _isTagihan,
              idPel: widget.idpel,
              totalLembar: widget.totalLembar,
              periode: widget.periodeTagihan,
              nomorReferensi: result.nomorReferensi ?? widget.nomorReferensi,
              tokenStroom: result.tokenStroom,
            ),
          ),
        );
        return;
      }

      if ((result.status == 'FAILED' || result.status == 'EXPIRED') &&
          !silent) {
        _pollTimer?.cancel();
      } else if (!silent && result.status == 'PENDING') {
        _showPurpleNotice(
          'Pembayaran berstatus PENDING. Selesaikan transaksi di Midtrans Sandbox lalu cek kembali.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  void _showPurpleNotice(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.robotoSlab(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF6B3FA0),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Future<void> _confirmExitPending() async {
    if (_currentStatus != 'PENDING') {
      Navigator.pop(context);
      return;
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFEFE8F8)),
        ),
        title: Text(
          'Transaksi Masih Pending',
          style: GoogleFonts.robotoSlab(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF3B0054),
          ),
        ),
        content: Text(
          'Pembayaran untuk IDPEL ${widget.idpel} (Order ${widget.orderId}) belum selesai. Ingin keluar dari halaman pembayaran?',
          style: GoogleFonts.poppins(fontSize: 13, color: const Color(0xFF2C1647)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Lanjutkan Bayar',
              style: GoogleFonts.robotoSlab(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF9867C5),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B3FA0),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text(
              'Keluar',
              style: GoogleFonts.robotoSlab(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (shouldLeave == true && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFailedOrExpired =
        _currentStatus == 'FAILED' || _currentStatus == 'EXPIRED';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFFAD84D4),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF6B3FA0), size: 26),
          onPressed: _confirmExitPending,
        ),
        title: Text(
          'Pembayaran PLN',
          style: GoogleFonts.robotoSlab(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF6B3FA0),
          ),
        ),
        actions: [
          if (_webViewController != null && !isFailedOrExpired)
            IconButton(
              tooltip: 'Muat Ulang',
              onPressed: () => _webViewController?.reload(),
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF6B3FA0)),
            ),
        ],
        bottom: (_webViewController != null && _loadProgress < 1.0)
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _loadProgress,
                  color: const Color(0xFF6B3FA0),
                  backgroundColor: Colors.white30,
                ),
              )
            : null,
      ),
      body: Column(
        children: [
          // Header ringkasan transaksi dengan gaya pastel ungu Xema
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F3FC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEFE8F8)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_isTagihan ? "PLN Tagihan" : "PLN Token"} · ${widget.idpel}',
                        style: GoogleFonts.robotoSlab(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF2C1647),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Order: ${widget.orderId}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF6B3FA0),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      widget.totalFormatted,
                      style: GoogleFonts.robotoSlab(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF2C1647),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isFailedOrExpired
                            ? const Color(0xFFC62828)
                            : const Color(0xFF9867C5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _currentStatus,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: isFailedOrExpired
                ? _buildStatusFallbackCard(isFailed: true)
                : (_webViewController != null
                    ? WebViewWidget(controller: _webViewController!)
                    : _buildStatusFallbackCard(isFailed: false)),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: const BoxDecoration(
            color: Color(0xFFF0F0F0),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 10,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _isChecking
                  ? null
                  : (isFailedOrExpired
                      ? () => Navigator.pop(context)
                      : () => _checkStatus(silent: false)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9867C5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: Text(
                isFailedOrExpired
                    ? 'Kembali & Coba Lagi'
                    : (_isChecking
                        ? 'Memeriksa Status...'
                        : 'Cek Status Pembayaran'),
                style: GoogleFonts.robotoSlab(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFallbackCard({required bool isFailed}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F3FC),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFEFE8F8)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isFailed
                    ? Icons.error_outline_rounded
                    : Icons.verified_user_rounded,
                size: 52,
                color: isFailed
                    ? const Color(0xFFC62828)
                    : const Color(0xFF9867C5),
              ),
              const SizedBox(height: 12),
              Text(
                isFailed
                    ? (_currentStatus == 'EXPIRED'
                        ? 'Pembayaran Kadaluarsa'
                        : 'Pembayaran Gagal')
                    : 'Menunggu Pembayaran Midtrans Sandbox',
                textAlign: TextAlign.center,
                style: GoogleFonts.robotoSlab(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2C1647),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isFailed
                    ? 'Transaksi ${widget.orderId} berstatus $_currentStatus. Silakan ulangi transaksi PLN Anda.'
                    : 'Selesaikan pembayaran Anda melalui Midtrans Sandbox.\nSetelah webhook/settlement diterima, Anda akan langsung diarahkan ke Bukti Transaksi.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  color: const Color(0xFF6B3FA0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
