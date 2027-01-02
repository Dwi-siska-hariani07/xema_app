import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Halaman checkout & simulator Midtrans Sandbox langsung di dalam aplikasi Flutter.
class MidtransWebViewScreen extends StatefulWidget {
  static const String simulatorUrl = 'https://simulator.sandbox.midtrans.com/';

  static const Set<String> _internalWebSchemes = {
    'http',
    'https',
    'about',
    'blob',
    'data',
    'javascript',
  };

  /// Menentukan apakah URL memakai skema non-HTTP (mis. `dana://`, `intent://`, `xema://`).
  static bool isNonHttpScheme(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme) return false;
    return !_internalWebSchemes.contains(uri.scheme.toLowerCase());
  }

  /// Mengekstrak URL HTTP/HTTPS fallback dari tautan Android `intent://` (jika ada).
  static Uri? extractFallbackHttpUri(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (!trimmed.toLowerCase().startsWith('intent://')) return null;
    final match = RegExp(r'S\.browser_fallback_url=([^;]+)').firstMatch(trimmed);
    if (match == null) return null;
    final decoded = Uri.decodeComponent(match.group(1)!);
    final uri = Uri.tryParse(decoded);
    if (uri == null || !uri.hasScheme) return null;
    final scheme = uri.scheme.toLowerCase();
    return (scheme == 'http' || scheme == 'https') ? uri : null;
  }

  /// Mengecek apakah URL menandakan checkout / pembayaran selesai.
  static bool isFinishUrl(String rawUrl) {
    final url = rawUrl.trim().toLowerCase();
    return url.contains('transaction_status=settlement') ||
        url.contains('transaction_status=capture') ||
        url.contains('/finish');
  }

  static String simulatorUrlForChannel(String? channel) {
    final normalized = (channel ?? '').trim().toLowerCase();
    return switch (normalized) {
      'bca' => 'https://simulator.sandbox.midtrans.com/bca/va/index',
      'bni' => 'https://simulator.sandbox.midtrans.com/bni/va/index',
      'bri' => 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=bri',
      'bsi' => 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=bsi',
      'cimb' => 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=cimb',
      'mandiri' => 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=mandiri',
      'permata' => 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=permata',
      'seabank' => 'https://simulator.sandbox.midtrans.com/openapi/va/index?bank=seabank',
      'indomaret' =>
        'https://simulator.sandbox.midtrans.com/indomaret/phoenix/index',
      'alfamart' => 'https://simulator.sandbox.midtrans.com/alfamart/index',
      'qris' || 'gopay' || 'dana' || 'ovo' || 'shopeepay' =>
        'https://simulator.sandbox.midtrans.com/v2/qris/index',
      _ => simulatorUrl,
    };
  }

  static bool isIndomaretSimulatorUrl(String rawUrl) {
    return rawUrl.trim().toLowerCase().contains(
      'simulator.sandbox.midtrans.com/indomaret',
    );
  }

  /// Mengisi kolom Merchant Id (`product_code`) secara otomatis di simulator Indomaret
  /// tanpa menyentuh `payment_code` sehingga kode pembayaran tetap disalin manual.
  static String buildIndomaretMerchantFillJs(String merchantId) {
    final encoded = jsonEncode(merchantId.trim());
    return '''
(function() {
  var mid = $encoded;
  if (!mid) return;
  var el = document.querySelector('input[name="product_code"], input#product_code');
  if (!el || el.value === mid) return;
  el.value = mid;
  el.dispatchEvent(new Event('input', { bubbles: true }));
  el.dispatchEvent(new Event('change', { bubbles: true }));
})();
''';
  }

  final String paymentUrl;
  final String title;
  final String confirmLabel;
  final bool showSimulatorShortcut;
  final String? simulatorChannel;
  final Future<String?> Function()? merchantIdLoader;

  const MidtransWebViewScreen({
    super.key,
    required this.paymentUrl,
    this.title = 'Midtrans Sandbox Checkout',
    this.confirmLabel = 'Cek Status Pembayaran',
    this.showSimulatorShortcut = true,
    this.simulatorChannel,
    this.merchantIdLoader,
  });

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  static const String _windowOpenBridgeJs = '''
(function() {
  if (window.__xemaWindowOpenPatched) return;
  window.__xemaWindowOpenPatched = true;
  window.open = function(url) {
    if (url && typeof url === 'string') {
      window.location.assign(url);
    }
    return window;
  };
  document.addEventListener('click', function(e) {
    var link = e.target && e.target.closest ? e.target.closest('a[target="_blank"]') : null;
    if (link && link.href) {
      e.preventDefault();
      window.location.assign(link.href);
    }
  }, true);
})();
''';

  late final WebViewController _controller;
  double _progress = 0;
  late bool _onSimulator;
  bool _hasPopped = false;
  String? _resolvedMerchantId;
  String _currentUrl = '';

  void _syncSimulatorFlag(String rawUrl) {
    _currentUrl = rawUrl;
    if (!mounted) return;
    final isSim = rawUrl.toLowerCase().contains('simulator.sandbox.midtrans.com');
    if (isSim != _onSimulator) {
      setState(() => _onSimulator = isSim);
    }
  }

  Future<void> _applyIndomaretMerchantFillIfReady(String url) async {
    if (!MidtransWebViewScreen.isIndomaretSimulatorUrl(url)) return;
    final mid = _resolvedMerchantId ?? await _ensureMerchantIdLoaded();
    if (!mounted || mid == null || mid.isEmpty) return;
    if (!MidtransWebViewScreen.isIndomaretSimulatorUrl(_currentUrl)) return;
    await _controller.runJavaScript(
      MidtransWebViewScreen.buildIndomaretMerchantFillJs(mid),
    );
  }

  Future<String?> _ensureMerchantIdLoaded() async {
    if (_resolvedMerchantId != null && _resolvedMerchantId!.isNotEmpty) {
      return _resolvedMerchantId;
    }

    if (!_onSimulator) {
      try {
        final raw = await _controller.runJavaScriptReturningResult(
          "(document.body && document.body.innerText) ? document.body.innerText : ''",
        );
        final text = raw.toString();
        final match = RegExp(
          r'Merchant\s*Id\s*[:#]?\s*([A-Z]\d{6,})',
          caseSensitive: false,
        ).firstMatch(text);
        if (match != null && (match.group(1) ?? '').isNotEmpty) {
          _resolvedMerchantId = match.group(1)!.trim();
          return _resolvedMerchantId;
        }
      } catch (_) {}
    }

    final loader = widget.merchantIdLoader;
    if (loader != null) {
      try {
        final fetched = await loader();
        if (fetched != null && fetched.trim().isNotEmpty) {
          _resolvedMerchantId = fetched.trim();
          return _resolvedMerchantId;
        }
      } catch (_) {}
    }
    return null;
  }

  void _finishCheckout() {
    if (!mounted || _hasPopped) return;
    _hasPopped = true;
    Navigator.pop(context, true);
  }

  NavigationDecision _handleNavigation(String rawUrl) {
    _syncSimulatorFlag(rawUrl);

    if (MidtransWebViewScreen.isFinishUrl(rawUrl)) {
      _finishCheckout();
      return NavigationDecision.prevent;
    }

    final fallbackUri = MidtransWebViewScreen.extractFallbackHttpUri(rawUrl);
    if (fallbackUri != null) {
      _controller.loadRequest(fallbackUri);
      return NavigationDecision.prevent;
    }

    if (MidtransWebViewScreen.isNonHttpScheme(rawUrl)) {
      return NavigationDecision.prevent;
    }

    return NavigationDecision.navigate;
  }

  @override
  void initState() {
    super.initState();
    _currentUrl = widget.paymentUrl;
    _onSimulator = widget.paymentUrl.contains('simulator.sandbox.midtrans.com');
    if (_onSimulator &&
        MidtransWebViewScreen.isIndomaretSimulatorUrl(widget.paymentUrl)) {
      _ensureMerchantIdLoaded();
    }
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) {
              setState(() => _progress = progress / 100.0);
            }
          },
          onPageFinished: (url) {
            _syncSimulatorFlag(url);
            _controller.runJavaScript(_windowOpenBridgeJs);
            _applyIndomaretMerchantFillIfReady(url);
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url == null || url.isEmpty) return;
            _syncSimulatorFlag(url);
            if (MidtransWebViewScreen.isFinishUrl(url)) {
              _finishCheckout();
            }
          },
          onNavigationRequest: (request) => _handleNavigation(request.url),
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  Future<void> _openSimulatorInPlace() async {
    final targetUrl =
        MidtransWebViewScreen.simulatorUrlForChannel(widget.simulatorChannel);
    if (MidtransWebViewScreen.isIndomaretSimulatorUrl(targetUrl)) {
      await _ensureMerchantIdLoaded();
    }
    if (!mounted) return;
    setState(() => _onSimulator = true);
    _controller.loadRequest(Uri.parse(targetUrl));
  }

  void _backToCheckoutLink() {
    setState(() => _onSimulator = false);
    _controller.loadRequest(Uri.parse(widget.paymentUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF6B3FA0),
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
                  color: const Color(0xFFD8C7EB),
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
                    color: const Color(0xFF7E51B3),
                  ),
                  label: Text(
                    _onSimulator ? 'Link Bayar' : 'Buka Simulator',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF7E51B3),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFAD84D4)),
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
                    backgroundColor: const Color(0xFF9867C5),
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
