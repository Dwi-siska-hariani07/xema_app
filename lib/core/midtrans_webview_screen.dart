import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Halaman checkout & simulator Midtrans Sandbox langsung di dalam aplikasi Flutter.
class MidtransWebViewScreen extends StatefulWidget {
  static const String simulatorUrl = 'https://simulator.sandbox.midtrans.com/';

  final String paymentUrl;
  final String title;
  final String confirmLabel;
  final bool showSimulatorShortcut;

  const MidtransWebViewScreen({
    super.key,
    required this.paymentUrl,
    this.title = 'Midtrans Sandbox Checkout',
    this.confirmLabel = 'Cek Status Pembayaran',
    this.showSimulatorShortcut = true,
  });

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  late bool _onSimulator;

  @override
  void initState() {
    super.initState();
    _onSimulator = widget.paymentUrl.contains('simulator.sandbox.midtrans.com');
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) {
              setState(() => _progress = progress / 100.0);
            }
          },
          onNavigationRequest: (request) {
            final url = request.url.toLowerCase();
            if (mounted) {
              final isSim = url.contains('simulator.sandbox.midtrans.com');
              if (isSim != _onSimulator) {
                setState(() => _onSimulator = isSim);
              }
            }
            if (url.contains('transaction_status=settlement') ||
                url.contains('transaction_status=capture') ||
                url.contains('/finish')) {
              if (mounted) {
                Navigator.pop(context, true);
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  void _openSimulatorInPlace() {
    setState(() => _onSimulator = true);
    _controller.loadRequest(Uri.parse(MidtransWebViewScreen.simulatorUrl));
  }

  void _backToCheckoutLink() {
    setState(() => _onSimulator = false);
    _controller.loadRequest(Uri.parse(widget.paymentUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF52086B),
        foregroundColor: Colors.white,
        title: Text(
          _onSimulator ? 'Midtrans Simulator' : widget.title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: _progress < 1.0
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress,
                  color: const Color(0xFFE498FF),
                  backgroundColor: Colors.white24,
                ),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 8,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              if (widget.showSimulatorShortcut) ...[
                OutlinedButton.icon(
                  onPressed: _onSimulator
                      ? _backToCheckoutLink
                      : _openSimulatorInPlace,
                  icon: Icon(
                    _onSimulator
                        ? Icons.receipt_long_rounded
                        : Icons.science_outlined,
                    size: 17,
                    color: const Color(0xFF772096),
                  ),
                  label: Text(
                    _onSimulator ? 'Link Bayar' : 'Buka Simulator',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF772096),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFD373FC)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: Text(
                    _onSimulator ? 'Selesai & Cek Status' : widget.confirmLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFCA31FF),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
