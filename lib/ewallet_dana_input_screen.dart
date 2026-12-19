import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/wallet_service.dart';
import 'core/xema_hover_scale.dart';
import 'ewallet_dana_nominal_screen.dart';

class EwalletDanaInputScreen extends StatefulWidget {
  final String merchantName;
  final String merchantIconPath;
  final int minDigits;
  final int maxDigits;

  const EwalletDanaInputScreen({
    super.key,
    this.merchantName = 'DANA',
    this.merchantIconPath = 'assets/images/ewallet_dana_icon.png',
    this.minDigits = 10,
    this.maxDigits = 13,
  });

  @override
  State<EwalletDanaInputScreen> createState() => _EwalletDanaInputScreenState();
}

class _EwalletDanaInputScreenState extends State<EwalletDanaInputScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();
  bool _isInputFocused = false;
  RecipientLookupResult? _lookupResult;
  int _lookupNonce = 0;

  @override
  void initState() {
    super.initState();
    _phoneFocusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isInputFocused = _phoneFocusNode.hasFocus;
        });
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  String get _digitsOnly =>
      WalletService.normalizePhoneDigits(_phoneController.text);

  bool get _isReadyToContinue {
    final digits = _digitsOnly;
    final spec = WalletService.operatorSpecForPhone(digits);
    if (spec == null) return false;
    if (digits.length < spec.minDigits || digits.length > spec.maxDigits) {
      return false;
    }
    return _lookupResult?.found == true && _lookupResult?.maskedName != null;
  }

  Future<void> _onPhoneChanged(String value) async {
    setState(() {});
    final digits = WalletService.normalizePhoneDigits(value);
    if (digits.length < 4) {
      if (_lookupResult != null) {
        setState(() => _lookupResult = null);
      }
      return;
    }

    final spec = WalletService.operatorSpecForPhone(digits);
    if (spec == null) {
      setState(() {
        _lookupResult = const RecipientLookupResult(
          found: false,
          validPrefix: false,
          message: 'Nomor ini tidak ditemukan',
        );
      });
      return;
    }

    if (digits.length > spec.maxDigits) {
      setState(() {
        _lookupResult = const RecipientLookupResult(
          found: false,
          validPrefix: true,
          message: 'Nomor ini tidak ditemukan',
        );
      });
      return;
    }

    if (digits.length < spec.minDigits) {
      if (_lookupResult != null) {
        setState(() => _lookupResult = null);
      }
      return;
    }

    final reqId = ++_lookupNonce;
    final res = await ApiService.lookupRecipient(
      rawPhone: digits,
      merchant: widget.merchantName,
    );
    if (!mounted || reqId != _lookupNonce) return;
    setState(() => _lookupResult = res);
  }

  void _showErrorNotice(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 120),
          content: Text(msg, style: GoogleFonts.poppins(fontSize: 12.5)),
          backgroundColor: const Color(0xFFC62828),
        ),
      );
  }

  Future<void> _onContinue() async {
    FocusScope.of(context).unfocus();
    final digits = _digitsOnly;
    final spec = WalletService.operatorSpecForPhone(digits);
    if (spec == null) {
      _showErrorNotice(
        digits.length < 4
            ? 'Nomor ${widget.merchantName} minimal ${widget.minDigits} digit.'
            : 'Nomor ini tidak ditemukan',
      );
      return;
    }
    if (digits.length < spec.minDigits) {
      _showErrorNotice('Nomor ${widget.merchantName} minimal ${spec.minDigits} digit.');
      return;
    }
    if (digits.length > spec.maxDigits) {
      _showErrorNotice('Nomor ini tidak ditemukan');
      return;
    }

    final res = await ApiService.lookupRecipient(
      rawPhone: digits,
      merchant: widget.merchantName,
    );
    if (!mounted) return;
    setState(() => _lookupResult = res);

    if (!res.found || res.maskedName == null) {
      _showErrorNotice(res.message);
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EwalletDanaNominalScreen(
          phoneNumber: digits,
          merchantName: widget.merchantName,
          merchantIconPath: widget.merchantIconPath,
          recipientMaskedName: res.maskedName!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. HEADER UNGU FIGMA
                    Container(
                      width: 393,
                      height: 110,
                      color: const Color(0xFFC736FE),
                      padding:
                          const EdgeInsets.only(top: 45, left: 16, right: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: const Icon(
                                  Icons.arrow_back,
                                  size: 26,
                                  color: Color(0xFF52086B),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                'E-Wallet',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF52086B),
                                ),
                              ),
                            ],
                          ),
                          Image.asset(
                            'assets/images/ewallet_header_wallet.png',
                            width: 30,
                            height: 30,
                            fit: BoxFit.contain,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // 2. KOTAK 1: NAMA MERCHANT (Asli Figma)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nama Merchant',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1E1E1E),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 345,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _isInputFocused
                                    ? const Color(0xFF00A2FD)
                                    : const Color(0xFFE2E2E2),
                                width: _isInputFocused ? 2.5 : 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Image.asset(
                                  widget.merchantIconPath,
                                  width: 32,
                                  height: 32,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  widget.merchantName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF1E1E1E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 3. KOTAK 2: NOMOR HANDPHONE (Keyboard Standar HP Tema Light)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nomor Handphone',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1E1E1E),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 345,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFD6D6D6),
                                width: 1.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _phoneController,
                                    focusNode: _phoneFocusNode,
                                    keyboardType: TextInputType.phone,
                                    keyboardAppearance: Brightness.light,
                                    textInputAction: TextInputAction.done,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(15),
                                    ],
                                    onChanged: _onPhoneChanged,
                                    onSubmitted: (_) => _onContinue(),
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1E1E1E),
                                      letterSpacing: 0.5,
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                Image.asset(
                                  'assets/images/ewallet_contact_icon.png',
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.contain,
                                ),
                              ],
                            ),
                          ),
                          if (_lookupResult != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _lookupResult!.found &&
                                      _lookupResult!.maskedName != null
                                  ? 'Nama penerima: ${_lookupResult!.maskedName}'
                                  : _lookupResult!.message,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _lookupResult!.found
                                    ? const Color(0xFF52086B)
                                    : const Color(0xFFC62828),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                // 4. TOMBOL "Lanjutkan" (Asli Figma)
                Positioned(
                  bottom: 60,
                  left: 28,
                  right: 28,
                  child: SizedBox(
                    height: 50,
                    child: XemaHoverScale(
                      enableGlow: _isReadyToContinue,
                      glowBorderRadius: BorderRadius.circular(14),
                      child: ElevatedButton(
                      onPressed: _onContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isReadyToContinue
                            ? const Color(0xFFCA31FF)
                            : const Color(0xFFD4D4D4),
                        foregroundColor: _isReadyToContinue
                            ? Colors.white
                            : const Color(0xFF7A7A7A),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Lanjutkan',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _isReadyToContinue
                              ? Colors.white
                              : const Color(0xFF7A7A7A),
                        ),
                      ),
                    ),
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
}
