import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/wallet_service.dart';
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

  String? _maskedRecipientPreview;
  bool _isLookingUp = false;
  int _lookupNonce = 0;

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  String get _digitsOnly =>
      WalletService.normalizePhoneDigits(_phoneController.text);

  bool get _hasValidPrefix =>
      _digitsOnly.startsWith('08') || _digitsOnly.startsWith('628');

  bool get _isNumberValid =>
      _digitsOnly.length >= widget.minDigits &&
      _digitsOnly.length <= widget.maxDigits &&
      _hasValidPrefix;

  Future<void> _onPhoneChanged(String value) async {
    setState(() {});
    final digits = WalletService.normalizePhoneDigits(value);
    if (digits.length < widget.minDigits ||
        digits.length > widget.maxDigits ||
        !(digits.startsWith('08') || digits.startsWith('628'))) {
      if (_maskedRecipientPreview != null || _isLookingUp) {
        setState(() {
          _maskedRecipientPreview = null;
          _isLookingUp = false;
        });
      }
      return;
    }

    final reqId = ++_lookupNonce;
    setState(() => _isLookingUp = true);
    final masked = await ApiService.lookupRecipientMaskedName(digits);
    if (!mounted || reqId != _lookupNonce) return;
    setState(() {
      _isLookingUp = false;
      _maskedRecipientPreview = masked;
    });
  }

  void _showQuickContacts() {
    final userPhoneDigits =
        WalletService.normalizePhoneDigits(WalletService.userPhone);
    final contacts = <Map<String, String>>[
      if (userPhoneDigits.isNotEmpty)
        {
          'name': WalletService.userName,
          'masked': WalletService.maskNameWithX(WalletService.userName),
          'phone': userPhoneDigits,
        },
      {
        'name': 'Annisa Liandes',
        'masked': WalletService.maskNameWithX('Annisa Liandes'),
        'phone': '085189898989',
      },
      {
        'name': 'Rina Putri',
        'masked': WalletService.maskNameWithX('Rina Putri'),
        'phone': '081234567890',
      },
      {
        'name': 'Budi Santoso',
        'masked': WalletService.maskNameWithX('Budi Santoso'),
        'phone': '085711223344',
      },
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pilih Kontak ${widget.merchantName}',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF52086B),
              ),
            ),
            const SizedBox(height: 12),
            ...contacts.map((c) {
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFF3D8FF),
                  child: Text(
                    c['name']![0].toUpperCase(),
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF52086B),
                    ),
                  ),
                ),
                title: Text(
                  '${c['masked']} (${c['name']})',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  c['phone']!,
                  style: GoogleFonts.poppins(fontSize: 13),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  FocusScope.of(context).unfocus();
                  _phoneController.text = c['phone']!;
                  _phoneController.selection = TextSelection.collapsed(
                    offset: _phoneController.text.length,
                  );
                  _onPhoneChanged(c['phone']!);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _onContinue() async {
    FocusScope.of(context).unfocus();
    final digits = _digitsOnly;
    if (digits.length < widget.minDigits || digits.length > widget.maxDigits) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 88),
            content: Text(
              'Nomor ${widget.merchantName} harus ${widget.minDigits} sampai ${widget.maxDigits} digit.',
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      return;
    }
    if (!_hasValidPrefix) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 88),
            content: Text(
              'Nomor ${widget.merchantName} harus diawali 08 atau 628.',
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            backgroundColor: const Color(0xFFC62828),
          ),
        );
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final maskedName = _maskedRecipientPreview ??
        await ApiService.lookupRecipientMaskedName(digits);
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EwalletDanaNominalScreen(
          phoneNumber: digits,
          merchantName: widget.merchantName,
          merchantIconPath: widget.merchantIconPath,
          recipientMaskedName: maskedName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final digitsLen = _digitsOnly.length;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          // 1. Header Ungu Figma
          Container(
            width: double.infinity,
            height: 110,
            color: const Color(0xFFC736FE),
            padding: const EdgeInsets.only(top: 45, left: 16, right: 18),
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

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. Nama Merchant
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
                    width: double.infinity,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF00A2FD),
                        width: 2.0,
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

                  const SizedBox(height: 24),

                  // 3. Nomor Handphone / Tujuan (Keyboard Standar HP Tema Light)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Nomor Handphone / Tujuan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E1E1E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$digitsLen/${widget.maxDigits} digit',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _isNumberValid
                              ? const Color(0xFF28A745)
                              : const Color(0xFF777777),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isNumberValid
                            ? const Color(0xFF28A745)
                            : const Color(0xFFD6D6D6),
                        width: 1.5,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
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
                              LengthLimitingTextInputFormatter(widget.maxDigits),
                            ],
                            onChanged: _onPhoneChanged,
                            onSubmitted: (_) => _onContinue(),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1E1E1E),
                              letterSpacing: 0.5,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  '08xxxxxxxxxx (${widget.minDigits}-${widget.maxDigits} digit)',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF9E9E9E),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: _showQuickContacts,
                          child: Image.asset(
                            'assets/images/ewallet_contact_icon.png',
                            width: 24,
                            height: 24,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),
                  Text(
                    'Ketentuan ${widget.merchantName}: minimal ${widget.minDigits} digit, maksimal ${widget.maxDigits} digit (awalan 08 / 628).',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: const Color(0xFF666666),
                    ),
                  ),

                  if (_isLookingUp) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFCA31FF),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Mengenali pemilik nomor ${widget.merchantName}...',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF52086B),
                          ),
                        ),
                      ],
                    ),
                  ] else if (_maskedRecipientPreview != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3D8FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_user_rounded,
                            size: 18,
                            color: Color(0xFF52086B),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pengguna ${widget.merchantName}: $_maskedRecipientPreview',
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF52086B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Tombol Lanjutkan
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _onContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isNumberValid
                        ? const Color(0xFFCA31FF)
                        : const Color(0xFFD4D4D4),
                    foregroundColor: Colors.white,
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
                      color: Colors.white,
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
}
