import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'bukti_transaksi_game_screen.dart';
import 'core/bank_payment_screen.dart';
import 'core/game_catalog.dart';
import 'core/wallet_service.dart';
import 'core/xema_pin_view.dart';

class TopUpGameUserScreen extends StatefulWidget {
  final GameCatalogItem? game;
  final String gameName;
  final String gameSubtitle;
  final String gameIcon;
  final String selectedPackage;
  final String selectedPrice;
  final int? selectedPriceAmount;

  const TopUpGameUserScreen({
    super.key,
    this.game,
    this.gameName = 'Mobile Legends:',
    this.gameSubtitle = 'Bang Bang',
    this.gameIcon = 'assets/images/game_mlbb.png',
    this.selectedPackage = '70 Diamonds',
    this.selectedPrice = 'Rp 33.000',
    this.selectedPriceAmount,
  });

  @override
  State<TopUpGameUserScreen> createState() => _TopUpGameUserScreenState();
}

class _TopUpGameUserScreenState extends State<TopUpGameUserScreen> {
  final TextEditingController _primaryCtrl = TextEditingController();
  final TextEditingController _secondaryCtrl = TextEditingController();
  final FocusNode _primaryFocus = FocusNode();
  final FocusNode _secondaryFocus = FocusNode();

  int _activeField = 0; // 0: Primary ID/Username, 1: Zone ID
  String? _errorMessage;

  GameCatalogItem get _resolvedGame =>
      widget.game ?? GameCatalog.fromGameName(widget.gameName);

  int get _basePriceAmount =>
      widget.selectedPriceAmount ??
      (int.tryParse(widget.selectedPrice.replaceAll(RegExp(r'[^0-9]'), '')) ??
          0);

  @override
  void initState() {
    super.initState();
    _primaryFocus.addListener(() {
      if (_primaryFocus.hasFocus && mounted) {
        setState(() => _activeField = 0);
      }
    });
    _secondaryFocus.addListener(() {
      if (_secondaryFocus.hasFocus && mounted) {
        setState(() => _activeField = 1);
      }
    });
  }

  @override
  void dispose() {
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    _primaryFocus.dispose();
    _secondaryFocus.dispose();
    super.dispose();
  }

  void _onKeyPress(String val) {
    final game = _resolvedGame;
    final ctrl = _activeField == 0 ? _primaryCtrl : _secondaryCtrl;
    final maxLen =
        _activeField == 0 ? game.maxPrimaryLength : game.maxSecondaryLength;

    if (!game.isAlphanumericAccount && !RegExp(r'^[0-9]$').hasMatch(val)) {
      return;
    }

    if (ctrl.text.length >= maxLen) return;

    setState(() {
      _errorMessage = null;
      final next = ctrl.text + val;
      ctrl.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    });
  }

  void _onBackspace() {
    final ctrl = _activeField == 0 ? _primaryCtrl : _secondaryCtrl;
    if (ctrl.text.isEmpty) return;

    setState(() {
      _errorMessage = null;
      final next = ctrl.text.substring(0, ctrl.text.length - 1);
      ctrl.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    });
  }

  bool get _isAccountReady =>
      GameCatalog.validateAccount(
        game: _resolvedGame,
        primaryId: _primaryCtrl.text.trim(),
        zoneId: _secondaryCtrl.text.trim(),
      ) ==
      null;

  void _onLanjutkan() {
    final game = _resolvedGame;
    final primary = _primaryCtrl.text.trim();
    final secondary = _secondaryCtrl.text.trim();

    final validationError = GameCatalog.validateAccount(
      game: game,
      primaryId: primary,
      zoneId: secondary,
    );

    if (validationError != null) {
      setState(() {
        _errorMessage = validationError;
      });
      return;
    }

    setState(() => _errorMessage = null);
    FocusScope.of(context).unfocus();

    final nickname = GameCatalog.lookupNickname(
      game: game,
      primaryId: primary,
      zoneId: secondary,
    );
    final formattedTarget = GameCatalog.formatTargetAccount(
      game: game,
      primaryId: primary,
      zoneId: secondary,
    );

    _showConfirmationSheet(
      game: game,
      primaryId: primary,
      zoneId: secondary,
      nickname: nickname,
      formattedTarget: formattedTarget,
    );
  }

  void _showConfirmationSheet({
    required GameCatalogItem game,
    required String primaryId,
    required String zoneId,
    required String nickname,
    required String formattedTarget,
  }) {
    String selectedPayment = 'wallet'; // 'wallet' | 'bank' | 'ewallet'
    String selectedBank = 'BCA';
    String selectedEwallet = 'GoPay';
    String? sheetError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x8C000000),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final basePrice = _basePriceAmount;
            final adminFee = selectedPayment == 'wallet' ? 0 : 1500;
            final totalAmt = basePrice + adminFee;
            final currentSaldo = WalletService.saldo;
            final isWalletInsufficient =
                selectedPayment == 'wallet' && currentSaldo < totalAmt;

            final paymentDisplay = selectedPayment == 'wallet'
                ? 'Saldo Xema Wallet'
                : selectedPayment == 'bank'
                    ? 'Transfer Bank $selectedBank'
                    : 'E-Wallet $selectedEwallet';

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Konfirmasi Transaksi',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.robotoSlab(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 22),
                            onPressed: () => Navigator.pop(sheetCtx),
                          ),
                        ],
                      ),
                      Text(
                        'Pastikan data akun game & metode pembayaran sudah benar.',
                        style: GoogleFonts.robotoSlab(
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: Color(0xFFE0E0E0)),
                      const SizedBox(height: 14),

                      // Ringkasan Item
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              game.gameIcon,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${game.fullTitle} • ${widget.selectedPackage}',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Rp ${WalletService.formatRupiah(basePrice)}',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF772096),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                      const Divider(height: 1, color: Color(0xFFE0E0E0)),
                      const SizedBox(height: 12),

                      // Detail Akun Game Terverifikasi
                      _buildDetailRow('Nickname', nickname),
                      const SizedBox(height: 8),
                      _buildDetailRow(game.primaryLabel, primaryId),
                      if (game.requiresZoneId) ...[
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          game.secondaryLabel ?? 'Zone ID',
                          zoneId,
                        ),
                      ],

                      const SizedBox(height: 14),
                      const Divider(height: 1, color: Color(0xFFE0E0E0)),
                      const SizedBox(height: 12),

                      // Pilihan Metode Pembayaran
                      Text(
                        'Metode Pembayaran',
                        style: GoogleFonts.robotoSlab(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildPaymentOptionTile(
                        title: 'Saldo Xema Wallet',
                        subtitle:
                            'Saldo: Rp ${WalletService.formatRupiah(currentSaldo)} • Admin Gratis',
                        icon: Icons.account_balance_wallet_rounded,
                        isSelected: selectedPayment == 'wallet',
                        onTap: () => setSheetState(() {
                          selectedPayment = 'wallet';
                          sheetError = null;
                        }),
                      ),
                      const SizedBox(height: 8),
                      _buildPaymentOptionTile(
                        title: 'Transfer Bank (Virtual Account)',
                        subtitle: 'BCA / BRI / BNI / Mandiri • Admin Rp 1.500',
                        icon: Icons.account_balance_rounded,
                        isSelected: selectedPayment == 'bank',
                        onTap: () => setSheetState(() {
                          selectedPayment = 'bank';
                          sheetError = null;
                        }),
                      ),
                      if (selectedPayment == 'bank') ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: ['BCA', 'BRI', 'BNI', 'Mandiri']
                              .map((bank) => ChoiceChip(
                                    label: Text(
                                      bank,
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 12,
                                        color: selectedBank == bank
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ),
                                    selected: selectedBank == bank,
                                    selectedColor: const Color(0xFFCA31FF),
                                    onSelected: (_) => setSheetState(
                                        () => selectedBank = bank),
                                  ))
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _buildPaymentOptionTile(
                        title: 'E-Wallet / Midtrans',
                        subtitle: 'GoPay / DANA / OVO • Admin Rp 1.500',
                        icon: Icons.qr_code_2_rounded,
                        isSelected: selectedPayment == 'ewallet',
                        onTap: () => setSheetState(() {
                          selectedPayment = 'ewallet';
                          sheetError = null;
                        }),
                      ),
                      if (selectedPayment == 'ewallet') ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: ['GoPay', 'DANA', 'OVO']
                              .map((ew) => ChoiceChip(
                                    label: Text(
                                      ew,
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 12,
                                        color: selectedEwallet == ew
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ),
                                    selected: selectedEwallet == ew,
                                    selectedColor: const Color(0xFFCA31FF),
                                    onSelected: (_) => setSheetState(
                                        () => selectedEwallet = ew),
                                  ))
                              .toList(),
                        ),
                      ],

                      const SizedBox(height: 14),
                      const Divider(height: 1, color: Color(0xFFE0E0E0)),
                      const SizedBox(height: 12),

                      _buildDetailRow(
                        'Biaya Admin',
                        adminFee == 0
                            ? 'Gratis'
                            : 'Rp ${WalletService.formatRupiah(adminFee)}',
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Total Bayar',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Rp ${WalletService.formatRupiah(totalAmt)}',
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.robotoSlab(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF772096),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (isWalletInsufficient) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFFB74D)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded,
                                  color: Color(0xFFE65100), size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Saldo Xema Wallet (Rp ${WalletService.formatRupiah(currentSaldo)}) kurang. Pilih Transfer Bank / E-Wallet di atas atau Top Up dulu.',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 11,
                                    color: const Color(0xFFE65100),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (sheetError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          sheetError!,
                          style: GoogleFonts.robotoSlab(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFC62828),
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      Center(
                        child: SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            onPressed: () {
                              if (selectedPayment == 'wallet' &&
                                  WalletService.saldo < totalAmt) {
                                setSheetState(() {
                                  sheetError =
                                      'Saldo tidak mencukupi. Gunakan metode Transfer Bank atau E-Wallet.';
                                });
                                return;
                              }

                              Navigator.pop(sheetCtx);

                              if (selectedPayment == 'wallet') {
                                Navigator.push(
                                  this.context,
                                  MaterialPageRoute(
                                    builder: (pinCtx) => XemaPinView(
                                      onBack: () => Navigator.pop(pinCtx),
                                      onPinSuccess: (_) {
                                        if (WalletService.saldo < totalAmt) {
                                          Navigator.pop(pinCtx);
                                          ScaffoldMessenger.of(this.context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Saldo Xema Wallet tidak mencukupi.'),
                                              backgroundColor:
                                                  Color(0xFFC62828),
                                            ),
                                          );
                                          return;
                                        }

                                        final txTime = DateTime.now();
                                        WalletService
                                            .recordLocalAndSyncTransaction(
                                          type: 'game',
                                          title:
                                              '${game.fullTitle} ${widget.selectedPackage}',
                                          targetNumber:
                                              '$formattedTarget • $nickname',
                                          provider: game.fullTitle,
                                          paymentMethod: 'Saldo Xema Wallet',
                                          totalAmount: totalAmt,
                                          adminFee: 0,
                                        );

                                        Navigator.pushReplacement(
                                          pinCtx,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                BuktiTransaksiGameScreen(
                                              gameTitle: game.fullTitle,
                                              packageName:
                                                  widget.selectedPackage,
                                              targetAccount: formattedTarget,
                                              nickname: nickname,
                                              paymentMethod:
                                                  'Saldo Xema Wallet',
                                              adminFeeLabel: 'Gratis',
                                              totalAmount:
                                                  'Rp ${WalletService.formatRupiah(totalAmt)}',
                                              transactionDate: GameCatalog
                                                  .formatTransactionDate(
                                                      txTime),
                                              transactionId: GameCatalog
                                                  .generateTransactionId(
                                                      game, txTime),
                                              orderId:
                                                  GameCatalog.generateOrderId(
                                                      game, txTime),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              } else {
                                final channel = selectedPayment == 'bank'
                                    ? selectedBank
                                    : selectedEwallet;
                                Navigator.push(
                                  this.context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        BankPaymentInstructionScreen(
                                      transactionType: 'game',
                                      title:
                                          '${game.fullTitle} ${widget.selectedPackage}',
                                      targetNumber:
                                          '$formattedTarget • $nickname',
                                      providerName: game.fullTitle,
                                      paymentMethodLabel: paymentDisplay,
                                      channelCode: channel,
                                      baseAmount: basePrice,
                                      adminFee: adminFee,
                                      displayTotalAmount: totalAmt,
                                      openMidtransGatewayOnInit: false,
                                      preferMidtransSnapLink: true,
                                      successReceiptBuilder: (_) {
                                        final txTime = DateTime.now();
                                        return BuktiTransaksiGameScreen(
                                          gameTitle: game.fullTitle,
                                          packageName: widget.selectedPackage,
                                          targetAccount: formattedTarget,
                                          nickname: nickname,
                                          paymentMethod: paymentDisplay,
                                          adminFeeLabel:
                                              'Rp ${WalletService.formatRupiah(adminFee)}',
                                          totalAmount:
                                              'Rp ${WalletService.formatRupiah(totalAmt)}',
                                          transactionDate: GameCatalog
                                              .formatTransactionDate(txTime),
                                          transactionId: GameCatalog
                                              .generateTransactionId(
                                                  game, txTime),
                                          orderId: GameCatalog.generateOrderId(
                                              game, txTime),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFCA31FF),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Konfirmasi & Bayar',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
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
        );
      },
    );
  }

  Widget _buildPaymentOptionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFAF0FE) : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFCA31FF)
                : const Color(0xFFE0E0E0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color:
                  isSelected ? const Color(0xFFCA31FF) : Colors.grey[700],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.robotoSlab(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.robotoSlab(
                      fontSize: 11,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              size: 20,
              color: isSelected ? const Color(0xFFCA31FF) : Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.robotoSlab(
            fontSize: 13,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.robotoSlab(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = _resolvedGame;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ========================================================
            // 1. TOP BAR / APPBAR ASLI PERSIS FIGMA
            // ========================================================
            Container(
              width: double.infinity,
              color: const Color(0xFFD373FC),
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Image.asset(
                      'assets/images/top_bar_header.png',
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 12,
                      width: 72,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ========================================================
            // 2. KONTEN UTAMA (SCROLLABLE)
            // ========================================================
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 18),

                    // ========================================================
                    // 2A. ROW INFO GAME + RINGKASAN ITEM TERPILIH
                    // ========================================================
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1F000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                game.gameIcon,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Container(
                              height: 64,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1C0823),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x1F000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    game.fullTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${widget.selectedPackage} • ${widget.selectedPrice}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.robotoSlab(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFE7A6FF),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ========================================================
                    // 2B. CONTAINER UNGU MUDA FORM INPUT AKUN GAME
                    // ========================================================
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 18),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF0FE),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0A000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Masukkan ${game.primaryLabel}',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Input Primary ID / Username Roblox
                          _buildAccountTextField(
                            key: const ValueKey('game_primary_input'),
                            controller: _primaryCtrl,
                            focusNode: _primaryFocus,
                            hintText: game.primaryHint,
                            isActive: _activeField == 0,
                            isAlphanumeric: game.isAlphanumericAccount,
                            maxLength: game.maxPrimaryLength,
                            width: game.requiresZoneId ? 220 : double.infinity,
                          ),

                          if (game.requiresZoneId) ...[
                            const SizedBox(height: 14),
                            _buildAccountTextField(
                              key: const ValueKey('game_zone_input'),
                              controller: _secondaryCtrl,
                              focusNode: _secondaryFocus,
                              hintText: game.secondaryHint ?? 'Zone ID',
                              isActive: _activeField == 1,
                              isAlphanumeric: false,
                              maxLength: game.maxSecondaryLength,
                              width: 145,
                            ),
                          ],

                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: const Color(0xFFEF9A9A)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      size: 18, color: Color(0xFFC62828)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: GoogleFonts.robotoSlab(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFC62828),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 16),

                          Text(
                            game.helperText,
                            style: GoogleFonts.robotoSlab(
                              fontSize: 12,
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),

                          const SizedBox(height: 20),

                          Center(
                            child: SizedBox(
                              width: 132,
                              height: 40,
                              child: ElevatedButton(
                                key: const ValueKey('game_continue_btn'),
                                onPressed: _onLanjutkan,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isAccountReady
                                      ? const Color(0xFFCA31FF)
                                      : const Color(0xFFD4D4D4),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 0,
                                  padding: EdgeInsets.zero,
                                ),
                                child: Text(
                                  'Lanjutkan',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _isAccountReady
                                        ? Colors.white
                                        : const Color(0xFF7A7A7A),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Tampilkan keypad numerik Figma khusus game berbasis angka ID
                    if (!game.isAlphanumericAccount) ...[
                      const SizedBox(height: 22),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Column(
                          children: [
                            _buildKeypadRow(['1', '2', '3', '-']),
                            const SizedBox(height: 10),
                            _buildKeypadRow(['4', '5', '6', '_']),
                            const SizedBox(height: 10),
                            _buildKeypadRow(['7', '8', '9', 'backspace']),
                            const SizedBox(height: 10),
                            _buildKeypadRow([',', '0', '.', 'check']),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountTextField({
    required Key key,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required bool isActive,
    required bool isAlphanumeric,
    required int maxLength,
    required double width,
  }) {
    return Container(
      width: width,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive ? const Color(0xFFCA31FF) : const Color(0xFFE0E0E0),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.centerLeft,
      child: TextField(
        key: key,
        controller: controller,
        focusNode: focusNode,
        keyboardType:
            isAlphanumeric ? TextInputType.text : TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            isAlphanumeric ? RegExp(r'[A-Za-z0-9_]') : RegExp(r'[0-9]'),
          ),
          LengthLimitingTextInputFormatter(maxLength),
        ],
        onChanged: (_) {
          if (_errorMessage != null) {
            setState(() => _errorMessage = null);
          }
        },
        onSubmitted: (_) => _onLanjutkan(),
        style: GoogleFonts.robotoSlab(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.robotoSlab(
            fontSize: 14,
            fontWeight: FontWeight.normal,
            color: Colors.grey[600],
          ),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildKeypadRow(List<String> keys) {
    return Row(
      children: keys.map((key) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: _buildKeyBtn(key),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildKeyBtn(String key) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (key == 'backspace') {
            _onBackspace();
          } else if (key == 'check') {
            _onLanjutkan();
          } else {
            _onKeyPress(key);
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFD9D9D9),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: _buildKeyContent(key),
        ),
      ),
    );
  }

  Widget _buildKeyContent(String key) {
    if (key == 'backspace') {
      return const Icon(
        Icons.backspace_outlined,
        size: 18,
        color: Colors.black,
      );
    } else if (key == 'check') {
      return const Icon(
        Icons.check,
        size: 20,
        color: Colors.black,
      );
    } else {
      return Text(
        key,
        style: GoogleFonts.robotoSlab(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      );
    }
  }
}
