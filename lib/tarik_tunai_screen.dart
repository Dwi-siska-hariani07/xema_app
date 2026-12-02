import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/wallet_service.dart';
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
  // 4: Bukti Transaksi Sukses
  int _currentStep = 0;

  String _selectedMethod = 'Bank BCA';
  String _selectedMethodLogo = 'assets/images/logo_bca.png';

  double _selectedAmount = 200000;
  double _adminFee = 5000;
  int? _hoveredNominalIndex;
  int? _pressedNominalIndex;

  String _pin = '';

  // Transaksi Data
  late String _txDate;
  late String _txId;
  late String _orderId;

  final List<Map<String, dynamic>> _nominalList = [
    {'amount': 100000.0, 'display': '100.000', 'sub': 'Rp103.000', 'fee': 3000.0},
    {'amount': 200000.0, 'display': '200.000', 'sub': 'Rp205.000', 'fee': 5000.0},
    {'amount': 500000.0, 'display': '500.000', 'sub': 'Rp 507.000', 'fee': 7000.0},
    {'amount': 1000000.0, 'display': '1.000.000', 'sub': 'Rp1.010.000', 'fee': 10000.0},
    {'amount': 5000000.0, 'display': '5.000.000', 'sub': 'Rp5.020.000', 'fee': 20000.0},
    {'amount': 10000000.0, 'display': '10.000.000', 'sub': 'Rp10.100.000', 'fee': 100000.0},
  ];

  @override
  void initState() {
    super.initState();
    _generateTransactionDetails();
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
    _txId =
        'A22026${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${random.nextInt(899999) + 100000}V';
    _orderId =
        'MLBEXIA${random.nextInt(899) + 100}FD${random.nextInt(899) + 100}C';
  }

  void _handlePinDigit(String digit) {
    if (_pin.length < 6) {
      setState(() {
        _pin += digit;
      });
      if (_pin.length == 6) {
        Future.delayed(const Duration(milliseconds: 300), () {
          // Proses penarikan saldo di WalletService
          WalletService.withdrawCash(
            method: _selectedMethod,
            amount: _selectedAmount,
            adminFee: _adminFee,
            date: _txDate,
          );
          setState(() {
            _currentStep = 4; // Bukti Transaksi
          });
        });
      }
    }
  }

  void _handlePinBackspace() {
    if (_pin.isNotEmpty) {
      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
      });
    }
  }

  void _handleBack() {
    if (_currentStep > 0 && _currentStep < 4) {
      setState(() {
        _currentStep--;
        if (_currentStep == 2) {
          _pin = '';
        }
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
        color: Color(0xFFCA31FF), // Warna ungu solid Figma Tarik Tunai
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
              color: const Color(0xFF6A0D8B),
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
        // VIA ATM
        _buildSectionHeader('VIA ATM', scale),
        _buildMethodItem(
          name: 'Bank BCA',
          logoPath: 'assets/images/logo_bca.png',
          scale: scale,
          onTap: () {
            setState(() {
              _selectedMethod = 'Bank BCA';
              _selectedMethodLogo = 'assets/images/logo_bca.png';
              _currentStep = 1;
            });
          },
        ),
        _buildMethodItem(
          name: 'ATMi',
          logoPath: 'assets/images/logo_atmi.png',
          scale: scale,
          onTap: () {
            setState(() {
              _selectedMethod = 'ATMi';
              _selectedMethodLogo = 'assets/images/logo_atmi.png';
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
              _currentStep = 1;
            });
          },
        ),
        _buildMethodItem(
          name: 'Alfamart',
          logoPath: 'assets/images/logo_alfamart.png',
          scale: scale,
          onTap: () {
            setState(() {
              _selectedMethod = 'Alfamart';
              _selectedMethodLogo = 'assets/images/logo_alfamart.png';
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
    return InkWell(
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
            Text(
              name,
              style: GoogleFonts.robotoSlab(
                fontSize: 15.5 * scale,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          ],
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

          SizedBox(height: 28 * scale),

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
        color: const Color(0xFFF3D8FF), // Background lavender pill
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
                color: Color(0xFF9E0CD6),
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
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 10 * scale),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _nominalList.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 24 * scale,
          crossAxisSpacing: 34 * scale,
          childAspectRatio: 153.0 / 102.0,
        ),
        itemBuilder: (context, index) {
          final item = _nominalList[index];
          final amount = item['amount'] as double;
          final display = item['display'] as String;
          final sub = item['sub'] as String;
          final fee = item['fee'] as double;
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
                  color: const Color(0xFFF3D8FF), // Lavender card Figma
                  borderRadius: BorderRadius.circular(15 * scale),
                  border: Border.all(
                    color: const Color(0xFFCA31FF),
                    width: isHighlighted ? 4.0 * scale : 1.0 * scale,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isHighlighted
                          ? const Color(0xFFCA31FF).withValues(alpha: 0.35)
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
                            'Total Pembayaran',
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
                            setState(() {
                              _currentStep = 3; // Ke PIN
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFCA31FF),
                            foregroundColor: Colors.white,
                            elevation: 4,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15 * scale),
                              side: const BorderSide(
                                color: Color(0xFF772096),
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

  // ===========================================================================
  // STEP 3: KONFIRMASI PIN (Figma 1770:2223)
  // ===========================================================================
  Widget _buildPinScreen() {
    final screenWidth = MediaQuery.of(context).size.width;
    final scale = screenWidth / 393.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar: Tombol Kembali bulat
            Padding(
              padding: EdgeInsets.fromLTRB(16 * scale, 12 * scale, 16 * scale, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _pin = '';
                      _currentStep = 2; // Kembali ke konfirmasi
                    });
                  },
                  child: Container(
                    width: 36 * scale,
                    height: 36 * scale,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 1.8),
                    ),
                    child: Icon(Icons.arrow_back, color: Colors.black, size: 20 * scale),
                  ),
                ),
              ),
            ),

            SizedBox(height: 20 * scale),

            // Icon Gembok/Kunci Squircle Otentik Figma
            Container(
              width: 72 * scale,
              height: 72 * scale,
              decoration: BoxDecoration(
                color: const Color(0xFF1E0A24), // Gelap Figma
                borderRadius: BorderRadius.circular(18 * scale),
              ),
              child: Center(
                child: Icon(
                  Icons.vpn_key_rounded,
                  color: const Color(0xFFCA31FF),
                  size: 38 * scale,
                ),
              ),
            ),

            SizedBox(height: 24 * scale),

            Text(
              'Konfirmasi PIN',
              style: GoogleFonts.robotoSlab(
                fontSize: 22 * scale,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 8 * scale),
            Text(
              'Masukkan 6-digit PIN Transaksi kamu',
              style: GoogleFonts.poppins(
                fontSize: 13 * scale,
                color: const Color(0xFF666666),
              ),
            ),

            SizedBox(height: 28 * scale),

            // 6 Indicator Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(6, (index) {
                final isFilled = index < _pin.length;
                return Container(
                  margin: EdgeInsets.symmetric(horizontal: 6 * scale),
                  width: 14 * scale,
                  height: 14 * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? const Color(0xFFCA31FF) : const Color(0xFFD9D9D9),
                  ),
                );
              }),
            ),

            const Spacer(),

            // Keypad 3-kolom Otentik Figma
            _buildPinKeypad(scale),

            SizedBox(height: 24 * scale),
          ],
        ),
      ),
    );
  }

  Widget _buildPinKeypad(double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40 * scale),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPinKey('1', scale),
              _buildPinKey('2', scale),
              _buildPinKey('3', scale),
            ],
          ),
          SizedBox(height: 20 * scale),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPinKey('4', scale),
              _buildPinKey('5', scale),
              _buildPinKey('6', scale),
            ],
          ),
          SizedBox(height: 20 * scale),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPinKey('7', scale),
              _buildPinKey('8', scale),
              _buildPinKey('9', scale),
            ],
          ),
          SizedBox(height: 20 * scale),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(width: 60 * scale),
              _buildPinKey('0', scale),
              // Tombol Ceklis / Hapus
              GestureDetector(
                onTap: _handlePinBackspace,
                child: Container(
                  width: 60 * scale,
                  height: 60 * scale,
                  alignment: Alignment.center,
                  child: Container(
                    width: 32 * scale,
                    height: 32 * scale,
                    decoration: const BoxDecoration(
                      color: Color(0xFFCA31FF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check, color: Colors.white, size: 20 * scale),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPinKey(String digit, double scale) {
    return GestureDetector(
      onTap: () => _handlePinDigit(digit),
      child: Container(
        width: 60 * scale,
        height: 60 * scale,
        color: Colors.transparent,
        alignment: Alignment.center,
        child: Text(
          digit,
          style: GoogleFonts.robotoSlab(
            fontSize: 26 * scale,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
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
                        color: Color(0xFFCA31FF),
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
                        color: const Color(0xFFF6E1FF),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(50 * scale),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFCA31FF).withValues(alpha: 0.25),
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
                              color: Color(0xFFCA31FF),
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
                                          'Metode Pembayaran\n(XEMA):',
                                          style: GoogleFonts.robotoSlab(
                                            fontSize: 15.5 * scale,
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
                                          'LISA ARUNIAH\n085*******656',
                                          textAlign: TextAlign.right,
                                          style: GoogleFonts.poppins(
                                            fontSize: 14 * scale,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 24 * scale),
                          Divider(
                            color: Colors.black.withValues(alpha: 0.22),
                            thickness: 1,
                            height: 1,
                          ),
                          SizedBox(height: 22 * scale),

                          // SUKSES! Badge
                          Center(
                            child: Text(
                              'SUKSES!',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 32 * scale,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFCA31FF),
                              ),
                            ),
                          ),

                          SizedBox(height: 22 * scale),

                          // ID Transaksi & Order ID
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14 * scale),
                            child: Column(
                              children: [
                                _buildReceiptRow('ID Transaksi:', _txId, scale),
                                SizedBox(height: 6 * scale),
                                _buildReceiptRow('Order ID:', _orderId, scale),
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
                  padding: EdgeInsets.symmetric(horizontal: 24 * scale),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50 * scale,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const BerandaScreen()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFCA31FF),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16 * scale),
                        ),
                        elevation: 3,
                      ),
                      child: Text(
                        'OK',
                        style: GoogleFonts.poppins(
                          fontSize: 16 * scale,
                          fontWeight: FontWeight.bold,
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
