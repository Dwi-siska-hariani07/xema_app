import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/wallet_service.dart';
import 'core/xema_hover_scale.dart';
import 'core/xema_pin_view.dart';
import 'beranda_screen.dart';

class TarikTunaiScreen extends StatefulWidget {
  const TarikTunaiScreen({super.key});

  @override
  State<TarikTunaiScreen> createState() => _TarikTunaiScreenState();
}

class _TarikTunaiScreenState extends State<TarikTunaiScreen> {
  // Step flow:
  // 0: Pilih Metode (VIA ATM / VIA Kasir Outlet)
  // 1: Pilih Nominal
  // 2: Konfirmasi Tarik Tunai
  // 3: Konfirmasi PIN
  // 4: Layar Kode Token (Menunggu Penarikan / Pending)
  // 5: Bukti Transaksi Sukses
  int _currentStep = 0;

  String _selectedMethod = 'ATM BCA';
  String _selectedMethodLogo = 'assets/images/logo_bca.png';

  double _selectedAmount = 200000;
  double _adminFee = 0;
  int _remainingFreeQuota = 20;
  int? _hoveredNominalIndex;
  int? _pressedNominalIndex;

  // Transaksi Data
  late String _txDate;
  late String _txId;
  int? _transactionId;
  String _withdrawalCode = '';
  int _expiresInMinutes = 15;
  int _remainingSeconds = 15 * 60;
  bool _isTokenExpired = false;
  String? _requestId;
  bool _isSubmitting = false;
  bool _isCheckingStatus = false;
  Timer? _pollingTimer;
  Timer? _countdownTimer;

  List<double> get _currentNominals => _selectedMethod == 'ATM BCA'
      ? const [100000, 200000, 300000, 400000, 500000, 600000]
      : const [50000, 100000, 150000, 200000, 250000, 300000];

  @override
  void initState() {
    super.initState();
    _generateTransactionDetails();
    _loadWithdrawalRules();
  }

  Future<void> _loadWithdrawalRules() async {
    final rules = await ApiService.fetchCashWithdrawalRules();
    if (!mounted || rules == null) return;
    setState(() {
      _remainingFreeQuota = rules['remaining_free_quota'] ?? 20;
      _adminFee = (rules['current_admin_fee'] ?? 0).toDouble();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startStatusPolling() {
    _pollingTimer?.cancel();
    if (_transactionId == null || ApiService.authToken == null) return;
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _checkPendingWithdrawalStatus(silent: true);
    });
  }

  void _startCountdownTimer({DateTime? expiresAt}) {
    _countdownTimer?.cancel();
    final secondsLeft = expiresAt != null
        ? expiresAt.difference(DateTime.now()).inSeconds
        : _expiresInMinutes * 60;
    _remainingSeconds = secondsLeft > 0 ? secondsLeft : 0;
    _isTokenExpired = _remainingSeconds <= 0;
    if (_isTokenExpired) {
      _pollingTimer?.cancel();
      return;
    }

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _currentStep != 4) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _pollingTimer?.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isTokenExpired = true;
        });
        // Sinkronkan status hangus ke backend jika online
        if (_transactionId != null && ApiService.authToken != null) {
          unawaited(ApiService.fetchTransactionStatus(_transactionId!));
        }
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  String _formatCountdown(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safe ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _checkPendingWithdrawalStatus({bool silent = false}) async {
    if (_transactionId == null ||
        _isCheckingStatus ||
        _currentStep != 4 ||
        _isTokenExpired) {
      return;
    }
    if (!silent) {
      setState(() => _isCheckingStatus = true);
    }
    final status = await ApiService.fetchTransactionStatus(_transactionId!);
    if (!mounted || _currentStep != 4) return;
    if (!silent) {
      setState(() => _isCheckingStatus = false);
    }
    if (status == 'success') {
      _pollingTimer?.cancel();
      _countdownTimer?.cancel();
      setState(() {
        _currentStep = 5;
      });
    } else if (status == 'failed') {
      _pollingTimer?.cancel();
      _countdownTimer?.cancel();
      setState(() {
        _remainingSeconds = 0;
        _isTokenExpired = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kode token penarikan hangus karena melewati batas waktu atau gagal. Saldo tidak terpotong.',
          ),
          backgroundColor: Color(0xFFC62828),
        ),
      );
    } else if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menunggu konfirmasi dari kasir / ATM / Web Admin.'),
        ),
      );
    }
  }

  void _generateTransactionDetails() {
    final now = DateTime.now();
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final monthName = months[now.month - 1];
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    _txDate = '${now.day} $monthName ${now.year} $timeStr WIB';
    final random = Random();
    final shortHex = List.generate(
      8,
      (_) => random.nextInt(16).toRadixString(16).toUpperCase(),
    ).join();
    _txId = 'XM-TT-$shortHex';
    _withdrawalCode = _generateLocalWithdrawalCode(_selectedMethod);
    _expiresInMinutes =
        (_selectedMethod == 'Indomaret' || _selectedMethod.contains('Alfamart'))
            ? 60
            : 15;
  }

  String _generateLocalWithdrawalCode(String method) {
    final random = Random();
    final digits = (random.nextInt(900000) + 100000).toString();
    final isOutlet = method == 'Indomaret' || method.contains('Alfamart');
    return isOutlet ? 'XM$digits' : digits;
  }

  String _newWithdrawalRequestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void _handleBack() {
    if (_currentStep == 4) {
      _pollingTimer?.cancel();
      _countdownTimer?.cancel();
      Navigator.pop(context);
      return;
    }
    if (_currentStep > 0 && _currentStep < 4) {
      setState(() {
        _currentStep--;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentStep == 3) {
      return _buildPinScreen();
    }
    if (_currentStep == 4) {
      return _buildTokenWaitingScreen();
    }
    if (_currentStep == 5) {
      return _buildBuktiTransaksiScreen();
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final scale = screenWidth / 393.0;

    return Scaffold(
      backgroundColor: _currentStep == 2 ? const Color(0xFFEBEBEB) : Colors.white,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Header Ungu Tarik Tunai Presisi Figma
            _buildPurpleHeader(scale),

            Expanded(
              child: _currentStep == 2
                  ? _buildConfirmationContent(scale)
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _buildStepContent(scale),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. HEADER UNGU OTENTIK FIGMA (Tarik Tunai + Back + Ikon Cash)
  // ===========================================================================
  Widget _buildPurpleHeader(double scale) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final headerHeight = 62.0 * scale + statusBarHeight;

    return Container(
      width: double.infinity,
      height: headerHeight,
      padding: EdgeInsets.fromLTRB(16 * scale, statusBarHeight + 6 * scale, 20 * scale, 12 * scale),
      decoration: const BoxDecoration(
        color: Color(0xFF9867C5), // Warna ungu solid Figma Tarik Tunai
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _handleBack,
                child: Container(
                  color: Colors.transparent,
                  padding: EdgeInsets.all(4 * scale),
                  child: Icon(
                    Icons.arrow_back,
                    color: Colors.black,
                    size: 26 * scale,
                  ),
                ),
              ),
              SizedBox(width: 14 * scale),
              Text(
                'Tarik Tunai',
                style: GoogleFonts.robotoSlab(
                  fontSize: 20 * scale,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          Image.asset(
            'assets/images/ic_cash_purple_header.png',
            width: 38 * scale,
            height: 24 * scale,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(
              Icons.money_rounded,
              color: const Color(0xFF6B3FA0),
              size: 28 * scale,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(double scale) {
    switch (_currentStep) {
      case 0:
        return _buildMethodSelectionContent(scale);
      case 1:
        return _buildNominalSelectionContent(scale);
      case 2:
        return _buildConfirmationContent(scale);
      default:
        return const SizedBox();
    }
  }

  // ===========================================================================
  // STEP 0: PILIH METODE (VIA ATM & VIA KASIR OUTLET) - Figma 1770:1913
  // ===========================================================================
  Widget _buildMethodSelectionContent(double scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // VIA ATM (Hanya ATM BCA)
        _buildSectionHeader('VIA ATM', scale),
        _buildMethodItem(
          name: 'ATM BCA',
          logoPath: 'assets/images/logo_bca.png',
          scale: scale,
          onTap: () {
            setState(() {
              _selectedMethod = 'ATM BCA';
              _selectedMethodLogo = 'assets/images/logo_bca.png';
              _generateTransactionDetails();
              _currentStep = 1;
            });
          },
        ),

        // VIA KASIR OUTLET
        _buildSectionHeader('VIA kasir outlet', scale),
        _buildMethodItem(
          name: 'Indomaret',
          logoPath: 'assets/images/logo_indomaret.png',
          scale: scale,
          onTap: () {
            setState(() {
              _selectedMethod = 'Indomaret';
              _selectedMethodLogo = 'assets/images/logo_indomaret.png';
              _generateTransactionDetails();
              _currentStep = 1;
            });
          },
        ),
        _buildMethodItem(
          name: 'Alfamart / Alfamidi',
          logoPath: 'assets/images/logo_alfamart.png',
          scale: scale,
          onTap: () {
            setState(() {
              _selectedMethod = 'Alfamart / Alfamidi';
              _selectedMethodLogo = 'assets/images/logo_alfamart.png';
              _generateTransactionDetails();
              _currentStep = 1;
            });
          },
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, double scale) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20 * scale, vertical: 12 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Colors.black.withValues(alpha: 0.15),
            width: 1.0,
          ),
        ),
      ),
      child: Text(
        title,
        style: GoogleFonts.robotoSlab(
          fontSize: 14 * scale,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _buildMethodItem({
    required String name,
    required String logoPath,
    required double scale,
    required VoidCallback onTap,
  }) {
    return XemaHoverScale(
      hoverScale: 1.015,
      pressScale: 0.98,
      child: InkWell(
        hoverColor: const Color(0x149867C5),
        splashColor: const Color(0x269867C5),
        onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20 * scale, vertical: 12 * scale),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.black.withValues(alpha: 0.12),
              width: 1.0,
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52 * scale,
              height: 38 * scale,
              padding: EdgeInsets.all(4 * scale),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8 * scale),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Image.asset(
                logoPath,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    name.substring(0, 1),
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16 * scale),
                  ),
                ),
              ),
            ),
            SizedBox(width: 18 * scale),
            Expanded(
              child: Text(
                name,
                style: GoogleFonts.robotoSlab(
                  fontSize: 15.5 * scale,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // ===========================================================================
  // STEP 1: PILIH NOMINAL (Figma 1770:1972 & 1770:2159)
  // ===========================================================================
  Widget _buildNominalSelectionContent(double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 14 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selected Method Card
          _buildSelectedMethodCard(scale),

          SizedBox(height: 24 * scale),

          // Sumber Saldo
          Text(
            'Sumber saldo',
            style: GoogleFonts.robotoSlab(
              fontSize: 15.5 * scale,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          SizedBox(height: 10 * scale),
          _buildSaldoAndaPill(scale),

          SizedBox(height: 16 * scale),

          // Info Kuota Gratis Admin 20x
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 14 * scale, vertical: 9 * scale),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F3FC),
              borderRadius: BorderRadius.circular(12 * scale),
              border: Border.all(color: const Color(0xFFEFE8F8)),
            ),
            child: Text(
              _remainingFreeQuota > 0
                  ? 'Gratis biaya admin ($_remainingFreeQuota/20x bulan ini). Setelahnya Rp 4.000.'
                  : 'Kuota gratis 20x bulan ini habis. Biaya admin Rp 4.000 per penarikan.',
              style: GoogleFonts.poppins(
                fontSize: 11.5 * scale,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF6B3FA0),
              ),
            ),
          ),

          SizedBox(height: 18 * scale),

          // Grid 6 Nominal Cards
          _buildNominalGrid(scale),
        ],
      ),
    );
  }

  Widget _buildSelectedMethodCard(double scale) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 12 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16 * scale),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10 * scale,
            offset: Offset(0, 4 * scale),
          ),
        ],
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52 * scale,
            height: 38 * scale,
            padding: EdgeInsets.all(4 * scale),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8 * scale),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 3,
                ),
              ],
            ),
            child: Image.asset(
              _selectedMethodLogo,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.account_balance),
            ),
          ),
          SizedBox(width: 16 * scale),
          Text(
            _selectedMethod,
            style: GoogleFonts.robotoSlab(
              fontSize: 16 * scale,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaldoAndaPill(double scale) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 12 * scale),
      decoration: BoxDecoration(
        color: const Color(0xFFEFE8F8), // Background lavender pill
        borderRadius: BorderRadius.circular(16 * scale),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/ic_wallet_purple_circle.png',
            width: 37 * scale,
            height: 35 * scale,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              width: 37 * scale,
              height: 35 * scale,
              decoration: const BoxDecoration(
                color: Color(0xFF7E51B3),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          SizedBox(width: 14 * scale),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SALDO ANDA',
                style: GoogleFonts.poppins(
                  fontSize: 10.5 * scale,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
              ValueListenableBuilder<double>(
                valueListenable: WalletService.saldoNotifier,
                builder: (context, saldoVal, _) {
                  return Text(
                    WalletService.formattedSaldo,
                    style: GoogleFonts.poppins(
                      fontSize: 17 * scale,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNominalGrid(double scale) {
    final nominals = _currentNominals;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 10 * scale),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: nominals.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 24 * scale,
          crossAxisSpacing: 34 * scale,
          childAspectRatio: 153.0 / 102.0,
        ),
        itemBuilder: (context, index) {
          final amount = nominals[index];
          final display = WalletService.formatRupiah(amount);
          final fee = _remainingFreeQuota > 0 ? 0.0 : 4000.0;
          final sub = 'Rp ${WalletService.formatRupiah(amount + fee)}';
          final isHighlighted =
              (_hoveredNominalIndex == index || _pressedNominalIndex == index);

          return MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hoveredNominalIndex = index),
            onExit: (_) {
              if (_hoveredNominalIndex == index) {
                setState(() => _hoveredNominalIndex = null);
              }
            },
            child: GestureDetector(
              onTapDown: (_) => setState(() => _pressedNominalIndex = index),
              onTapCancel: () {
                if (_pressedNominalIndex == index) {
                  setState(() => _pressedNominalIndex = null);
                }
              },
              onTap: () {
                setState(() {
                  _pressedNominalIndex = null;
                  _hoveredNominalIndex = null;
                  _selectedAmount = amount;
                  _adminFee = fee;
                  _currentStep = 2; // Ke Konfirmasi
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                padding: EdgeInsets.fromLTRB(14 * scale, 10 * scale, 8 * scale, 10 * scale),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE8F8), // Lavender card Figma
                  borderRadius: BorderRadius.circular(15 * scale),
                  border: Border.all(
                    color: const Color(0xFF9867C5),
                    width: isHighlighted ? 4.0 * scale : 1.0 * scale,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isHighlighted
                          ? const Color(0xFF9867C5).withValues(alpha: 0.35)
                          : Colors.black.withValues(alpha: 0.10),
                      blurRadius: isHighlighted ? 10 * scale : 6 * scale,
                      offset: Offset(0, 4 * scale),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        display,
                        style: GoogleFonts.poppins(
                          fontSize: 26 * scale,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                          height: 1.2,
                        ),
                      ),
                    ),
                    SizedBox(height: 6 * scale),
                    Padding(
                      padding: EdgeInsets.only(left: 2 * scale),
                      child: Text(
                        sub,
                        style: GoogleFonts.poppins(
                          fontSize: 13 * scale,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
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
    );
  }

  // ===========================================================================
  // STEP 2: KONFIRMASI TARIK TUNAI - Figma 1770:2080
  // ===========================================================================
  Widget _buildConfirmationContent(double scale) {
    final double totalPayment = _selectedAmount + _adminFee;
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Area Atas: Kartu Metode & Sumber Saldo
              Padding(
                padding: EdgeInsets.fromLTRB(16 * scale, 14 * scale, 16 * scale, 24 * scale),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSelectedMethodCard(scale),
                    SizedBox(height: 24 * scale),
                    Text(
                      'Sumber saldo',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 15.5 * scale,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 10 * scale),
                    _buildSaldoAndaPill(scale),
                  ],
                ),
              ),

              const Spacer(),

              // Detail Card Putih Sesuai Tata Letak & Font Figma 1770:2080
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(35 * scale),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 12 * scale,
                      offset: Offset(0, -2 * scale),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(22 * scale, 42 * scale, 22 * scale, 32 * scale),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(left: 29 * scale),
                            child: Text(
                              'Tarik Tunai',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 24 * scale,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          SizedBox(height: 16 * scale),
                          Row(
                            children: [
                              Container(
                                width: 43 * scale,
                                height: 40 * scale,
                                padding: EdgeInsets.all(3 * scale),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10 * scale),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  _selectedMethodLogo,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              SizedBox(width: 14 * scale),
                              Text(
                                _selectedMethod,
                                style: GoogleFonts.robotoSlab(
                                  fontSize: 16 * scale,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Container(
                      width: double.infinity,
                      height: 7 * scale,
                      color: const Color(0xFFD9D9D9),
                    ),

                    SizedBox(height: 20 * scale),

                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24 * scale),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Penarikan',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 24 * scale,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 6 * scale),
                          Text(
                            'Rp ${WalletService.formatRupiah(totalPayment)}',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 20 * scale,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 45 * scale),

                    // Tombol Konfirmasi Magenta Sesuai Figma
                    Center(
                      child: SizedBox(
                        width: 188 * scale,
                        height: 44.5 * scale,
                        child: ElevatedButton(
                          onPressed: () {
                            if (WalletService.saldo < totalPayment) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Saldo Xema Wallet tidak mencukupi untuk penarikan ini.'),
                                  backgroundColor: Color(0xFFC62828),
                                ),
                              );
                              return;
                            }
                            _requestId = _newWithdrawalRequestId();
                            _withdrawalCode =
                                _generateLocalWithdrawalCode(_selectedMethod);
                            _expiresInMinutes =
                                (_selectedMethod == 'Indomaret' ||
                                        _selectedMethod.contains('Alfamart'))
                                    ? 60
                                    : 15;
                            setState(() {
                              _currentStep = 3; // Ke PIN
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF9867C5),
                            foregroundColor: Colors.white,
                            elevation: 4,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15 * scale),
                              side: const BorderSide(
                                color: Color(0xFF7E51B3),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Text(
                            'Konfirmasi',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 20 * scale,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: 24 * scale + bottomPadding),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPinScreen() {
    return Stack(
      children: [
        XemaPinView(
          showDigitsInDots: false,
          onBack: () {
            if (_isSubmitting) return;
            setState(() {
              _currentStep = 2;
            });
          },
          onPinSuccess: (pin) async {
            if (_isSubmitting) return;
            if (ApiService.authToken != null) {
              setState(() => _isSubmitting = true);
              final requestId = _requestId ?? _newWithdrawalRequestId();
              _requestId = requestId;
              final result = await ApiService.submitCashWithdrawal(
                method: _selectedMethod,
                amount: _selectedAmount.round(),
                adminFee: _adminFee.round(),
                pin: pin,
                requestId: requestId,
              );
              if (!mounted) return;
              if (result.error != null || result.transaction == null) {
                setState(() => _isSubmitting = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      result.error ?? 'Tarik tunai gagal diproses.',
                    ),
                    backgroundColor: const Color(0xFFC62828),
                  ),
                );
                return;
              }
              final tx = result.transaction!;
              final meta = tx['metadata'] is Map<String, dynamic>
                  ? tx['metadata'] as Map<String, dynamic>
                  : null;
              final parsedExpiresAt = meta?['expires_at'] != null
                  ? DateTime.tryParse(meta!['expires_at'].toString())
                  : null;
              _requestId = null;
              setState(() {
                _isSubmitting = false;
                _transactionId = (tx['id'] as num?)?.toInt();
                _txId = (tx['reference_no'] ?? _txId).toString();
                _withdrawalCode = (tx['target_number'] ??
                        meta?['withdrawal_code'] ??
                        _withdrawalCode)
                    .toString();
                _expiresInMinutes =
                    (meta?['expires_in_minutes'] as num?)?.toInt() ??
                        _expiresInMinutes;
                _isTokenExpired = false;
                _currentStep = 4;
              });
              _startCountdownTimer(expiresAt: parsedExpiresAt);
              _startStatusPolling();
              return;
            }

            setState(() {
              _isTokenExpired = false;
              _currentStep = 4;
            });
            _startCountdownTimer();
          },
        ),
        if (_isSubmitting)
          Container(
            color: Colors.black.withValues(alpha: 0.28),
            child: const Center(
              child: CircularProgressIndicator(color: Color(0xFF9867C5)),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // STEP 4: LAYAR KODE TOKEN (MENUNGGU PENARIKAN / PENDING + AUTO POLLING)
  // ===========================================================================
  Widget _buildTokenWaitingScreen() {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = screenWidth / 393.0;
    final totalPayment = _selectedAmount + _adminFee;
    final isAtm = _selectedMethod == 'ATM BCA';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildPurpleHeader(scale),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20 * scale, vertical: 18 * scale),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: EdgeInsets.all(18 * scale),
                    decoration: BoxDecoration(
                      color: _isTokenExpired
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFF7F3FC),
                      borderRadius: BorderRadius.circular(18 * scale),
                      border: Border.all(
                        color: _isTokenExpired
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFAD84D4),
                        width: 1.4,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12 * scale,
                            vertical: 5 * scale,
                          ),
                          decoration: BoxDecoration(
                            color: _isTokenExpired
                                ? const Color(0xFFFEE2E2)
                                : const Color(0xFFFFF3CD),
                            borderRadius: BorderRadius.circular(20 * scale),
                            border: Border.all(
                              color: _isTokenExpired
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFFFFC107),
                            ),
                          ),
                          child: Text(
                            _isTokenExpired
                                ? 'Token Hangus'
                                : 'Menunggu Penarikan',
                            style: GoogleFonts.poppins(
                              fontSize: 12 * scale,
                              fontWeight: FontWeight.w700,
                              color: _isTokenExpired
                                  ? const Color(0xFFB91C1C)
                                  : const Color(0xFF856404),
                            ),
                          ),
                        ),
                        SizedBox(height: 12 * scale),
                        Text(
                          'Kode Token $_selectedMethod',
                          style: GoogleFonts.robotoSlab(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.w600,
                            color: _isTokenExpired
                                ? const Color(0xFF6B7280)
                                : const Color(0xFF6B3FA0),
                          ),
                        ),
                        SizedBox(height: 8 * scale),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            vertical: 14 * scale,
                            horizontal: 16 * scale,
                          ),
                          decoration: BoxDecoration(
                            color: _isTokenExpired
                                ? const Color(0xFFF3F4F6)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12 * scale),
                            border: Border.all(
                              color: _isTokenExpired
                                  ? const Color(0xFFD1D5DB)
                                  : const Color(0xFF9867C5),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SelectableText(
                                _withdrawalCode,
                                style: GoogleFonts.poppins(
                                  fontSize: 28 * scale,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 3,
                                  decoration: _isTokenExpired
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: _isTokenExpired
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF6B3FA0),
                                ),
                              ),
                              SizedBox(width: 8 * scale),
                              IconButton(
                                icon: Icon(
                                  Icons.copy_rounded,
                                  color: _isTokenExpired
                                      ? const Color(0xFF9CA3AF)
                                      : const Color(0xFF9867C5),
                                ),
                                onPressed: _isTokenExpired
                                    ? null
                                    : () {
                                        Clipboard.setData(
                                          ClipboardData(text: _withdrawalCode),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Kode token disalin.'),
                                          ),
                                        );
                                      },
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 10 * scale),
                        Text(
                          _isTokenExpired
                              ? 'Batas waktu $_expiresInMinutes menit berakhir • Kode otomatis hangus'
                              : 'Batas waktu ${_formatCountdown(_remainingSeconds)} ($_expiresInMinutes menit) • Total Rp ${WalletService.formatRupiah(totalPayment)}',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 12.5 * scale,
                            fontWeight: FontWeight.w600,
                            color: _isTokenExpired
                                ? const Color(0xFFB91C1C)
                                : Colors.black87,
                          ),
                        ),
                        if (!_isTokenExpired) ...[
                          SizedBox(height: 4 * scale),
                          Text(
                            'Jika tidak ditarik sebelum waktu habis, kode token otomatis hangus.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 11 * scale,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 16 * scale),
                  Container(
                    padding: EdgeInsets.all(14 * scale),
                    decoration: BoxDecoration(
                      color: _isTokenExpired
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFF7F3FC),
                      borderRadius: BorderRadius.circular(12 * scale),
                      border: Border.all(
                        color: _isTokenExpired
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFEFE8F8),
                      ),
                    ),
                    child: Text(
                      _isTokenExpired
                          ? 'Kode token penarikan sudah hangus karena tidak digunakan sebelum batas waktu $_expiresInMinutes menit berakhir. Saldo Xema Wallet kamu tidak terpotong.'
                          : isAtm
                              ? '1. Pilih menu Transaksi Tanpa Kartu di ATM BCA.\n'
                                '2. Masukkan nomor HP Xema & kode token di atas.\n'
                                '3. Bukti transaksi akan muncul otomatis setelah penarikan dikonfirmasi.'
                              : '1. Datang ke kasir $_selectedMethod dan sampaikan ingin Tarik Tunai Xema.\n'
                                '2. Sebutkan kode token di atas beserta nomor HP terdaftar.\n'
                                '3. Bukti transaksi akan muncul otomatis setelah kasir mengonfirmasi.',
                      style: GoogleFonts.poppins(
                        fontSize: 12.5 * scale,
                        height: 1.5,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  SizedBox(height: 16 * scale),
                  if (!_isTokenExpired)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 14 * scale,
                          height: 14 * scale,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF9867C5),
                          ),
                        ),
                        SizedBox(width: 8 * scale),
                        Flexible(
                          child: Text(
                            isAtm
                                ? 'Menunggu penarikan di ATM BCA...'
                                : 'Menunggu penarikan di kasir $_selectedMethod...',
                            style: GoogleFonts.poppins(
                              fontSize: 12 * scale,
                              color: const Color(0xFF666666),
                            ),
                          ),
                        ),
                      ],
                    ),
                  SizedBox(height: 22 * scale),
                  if (_isTokenExpired) ...[
                    OutlinedButton(
                      onPressed: () {
                        _pollingTimer?.cancel();
                        _countdownTimer?.cancel();
                        setState(() {
                          _transactionId = null;
                          _requestId = null;
                          _isTokenExpired = false;
                          _generateTransactionDetails();
                          _currentStep = 1;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF9867C5),
                        side: const BorderSide(color: Color(0xFF9867C5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14 * scale),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14 * scale),
                      ),
                      child: Text(
                        'Buat Kode Baru',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: 10 * scale),
                  ],
                  ElevatedButton(
                    onPressed: () {
                      _pollingTimer?.cancel();
                      _countdownTimer?.cancel();
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const BerandaScreen()),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9867C5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14 * scale),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 14 * scale),
                    ),
                    child: Text(
                      'Kembali ke Beranda',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // STEP 4: BUKTI TRANSAKSI SUKSES (Figma 1770:2256)
  // ===========================================================================
  Widget _buildBuktiTransaksiScreen() {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = screenWidth / 393.0;
    final totalPayment = _selectedAmount + _adminFee;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                // Header Ungu dengan Party Popper & Share Button
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 240 * scale,
                      decoration: const BoxDecoration(
                        color: Color(0xFF9867C5),
                      ),
                    ),

                    // Party Popper Illustration (terlihat penuh di atas card)
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 12 * scale,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Image.asset(
                          'assets/images/party_popper.png',
                          width: 118 * scale,
                          height: 110 * scale,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.celebration_rounded,
                            color: Colors.white,
                            size: 80,
                          ),
                        ),
                      ),
                    ),

                    // Share Button (Top Right)
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 10 * scale,
                      right: 18 * scale,
                      child: GestureDetector(
                        onTap: () {},
                        child: Icon(
                          Icons.share_outlined,
                          color: Colors.white,
                          size: 26 * scale,
                        ),
                      ),
                    ),

                    // Card Bukti Transaksi (#F6E1FF) diturunkan agar logo atas tampak penuh
                    Container(
                      margin: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top + 162 * scale,
                        left: 21 * scale,
                        right: 21 * scale,
                      ),
                      padding: EdgeInsets.fromLTRB(0, 22 * scale, 0, 22 * scale),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F3FC),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(50 * scale),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF9867C5).withValues(alpha: 0.25),
                            blurRadius: 18 * scale,
                            offset: Offset(0, 8 * scale),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Badge Ceklis Sukses Bulat
                          Container(
                            width: 64 * scale,
                            height: 64 * scale,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF9867C5),
                            ),
                            child: const Icon(Icons.check, color: Colors.white, size: 38),
                          ),

                          SizedBox(height: 8 * scale),

                          Text(
                            'Bukti Transaksi',
                            style: GoogleFonts.robotoSlab(
                              fontSize: 24 * scale,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),

                          SizedBox(height: 20 * scale),

                          // Tanggal & Metode
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12 * scale),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          'Tanggal Transaksi',
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 15.5 * scale,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8 * scale),
                                    Expanded(
                                      flex: 5,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          _txDate,
                                          style: GoogleFonts.poppins(
                                            fontSize: 14 * scale,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6 * scale),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          'Tarik Tunai Dari:',
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 15 * scale,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8 * scale),
                                    Expanded(
                                      flex: 5,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          'XEMA - ${WalletService.displayUserName}\n${WalletService.maskedUserPhone}',
                                          textAlign: TextAlign.right,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13.5 * scale,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8 * scale),
                                _buildReceiptRow(
                                  'Tarik Tunai Melalui:',
                                  _selectedMethod,
                                  scale,
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 22 * scale),
                          Divider(
                            color: Colors.black.withValues(alpha: 0.22),
                            thickness: 1,
                            height: 1,
                          ),
                          SizedBox(height: 20 * scale),

                          // SUKSES! Badge
                          Center(
                            child: Text(
                              'SUKSES!',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 32 * scale,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF9867C5),
                              ),
                            ),
                          ),

                          SizedBox(height: 20 * scale),

                          // ID Transaksi & Kode Penarikan (Ringkas & Jelas)
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14 * scale),
                            child: Column(
                              children: [
                                _buildReceiptRow('ID Transaksi:', _txId, scale),
                                SizedBox(height: 8 * scale),
                                _buildReceiptRow(
                                  'Kode Penarikan:',
                                  _withdrawalCode,
                                  scale,
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 22 * scale),
                          Divider(
                            color: Colors.black.withValues(alpha: 0.22),
                            thickness: 1,
                            height: 1,
                          ),
                          SizedBox(height: 28 * scale),
                          Divider(
                            color: Colors.black.withValues(alpha: 0.22),
                            thickness: 1,
                            height: 1,
                          ),
                          SizedBox(height: 18 * scale),

                          // TOTAL
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 22 * scale),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'TOTAL',
                                  style: GoogleFonts.robotoSlab(
                                    fontSize: 20 * scale,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black,
                                  ),
                                ),
                                SizedBox(width: 12 * scale),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'Rp ${WalletService.formatRupiah(totalPayment)}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 24 * scale,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 24 * scale),
                const Spacer(),

                // Tombol OK di Bagian Bawah Layar
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16 * scale),
                  child: SizedBox(
                    width: double.infinity,
                    height: 49,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const BerandaScreen()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF9867C5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: const BorderSide(color: Colors.black, width: 1.0),
                        ),
                        elevation: 0,
                      ),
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

                SizedBox(height: 24 * scale + bottomPadding),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, double scale) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: GoogleFonts.robotoSlab(
              fontSize: 15.5 * scale,
              fontWeight: FontWeight.w600,
              color: Colors.black,
              height: 1.3,
            ),
          ),
        ),
        SizedBox(width: 8 * scale),
        Expanded(
          flex: 6,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.robotoSlab(
                fontSize: 15.5 * scale,
                fontWeight: FontWeight.w600,
                color: Colors.black,
                height: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
