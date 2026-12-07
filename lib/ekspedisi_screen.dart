import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_service.dart';
import 'core/map_picker_screen.dart';
import 'core/wallet_service.dart';

/// Halaman Layanan Ekspedisi & Peta Lokasi Pengiriman (Integrasi API RajaOngkir-style + Maps).
class EkspedisiScreen extends StatefulWidget {
  const EkspedisiScreen({super.key});

  @override
  State<EkspedisiScreen> createState() => _EkspedisiScreenState();
}

class _EkspedisiScreenState extends State<EkspedisiScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final TextEditingController _itemController =
      TextEditingController(text: 'Kartu Fisik Xema Member');
  final TextEditingController _originController =
      TextEditingController(text: 'Jakarta Pusat');
  final TextEditingController _destinationController =
      TextEditingController(text: 'Bandung');
  final TextEditingController _addressController =
      TextEditingController(text: 'Jl. Asia Afrika No. 12, Bandung');
  final TextEditingController _weightController =
      TextEditingController(text: '500');

  double _latitude = -6.9175;
  double _longitude = 107.6191;

  bool _isLoadingRates = false;
  bool _isSubmittingShipment = false;
  bool _isLoadingShipments = false;

  List<Map<String, dynamic>> _rates = [];
  int? _selectedRateIndex;
  List<Map<String, dynamic>> _myShipments = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _checkRates();
    _loadShipments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _itemController.dispose();
    _originController.dispose();
    _destinationController.dispose();
    _addressController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _checkRates() async {
    final destination = _destinationController.text.trim();
    final weight = int.tryParse(_weightController.text.trim()) ?? 500;
    if (destination.isEmpty) {
      _showNotice('Masukkan kota tujuan pengiriman terlebih dahulu.', isError: true);
      return;
    }

    setState(() {
      _isLoadingRates = true;
      _selectedRateIndex = null;
    });

    final apiRates = await ApiService.fetchShippingRates(
      originCity: _originController.text.trim().isEmpty
          ? 'Jakarta Pusat'
          : _originController.text.trim(),
      destinationCity: destination,
      weightGram: weight < 100 ? 100 : weight,
    );

    if (!mounted) return;
    final kg = (weight / 1000).ceil().clamp(1, 50);
    setState(() {
      _isLoadingRates = false;
      _rates = apiRates.isNotEmpty
          ? apiRates
          : [
              {
                'courier': 'jne',
                'service': 'REG',
                'cost': 12000 * kg,
                'etd': '1-2 hari',
              },
              {
                'courier': 'jne',
                'service': 'YES',
                'cost': 24000 * kg,
                'etd': '1 hari',
              },
              {
                'courier': 'tiki',
                'service': 'ECO',
                'cost': 11000 * kg,
                'etd': '2-3 hari',
              },
              {
                'courier': 'pos',
                'service': 'Reguler',
                'cost': 10000 * kg,
                'etd': '2-4 hari',
              },
            ];
      if (_rates.isNotEmpty) {
        _selectedRateIndex = 0;
      }
    });
  }

  Future<void> _loadShipments() async {
    setState(() => _isLoadingShipments = true);
    final rows = await ApiService.fetchShipments();
    if (!mounted) return;
    setState(() {
      _isLoadingShipments = false;
      _myShipments = rows;
    });
  }

  Future<void> _pickLocationOnMap() async {
    final picked = await Navigator.push<PickedMapLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLat: _latitude,
          initialLng: _longitude,
          title: 'Pilih Titik Alamat di Peta',
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _latitude = picked.latitude;
        _longitude = picked.longitude;
      });
      _showNotice(
        'Titik lokasi diperbarui (${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)})',
      );
    }
  }

  Future<void> _submitShipment() async {
    if (_selectedRateIndex == null || _selectedRateIndex! >= _rates.length) {
      _showNotice('Pilih layanan kurir terlebih dahulu.', isError: true);
      return;
    }
    if (_addressController.text.trim().isEmpty) {
      _showNotice('Alamat lengkap tujuan wajib diisi.', isError: true);
      return;
    }

    final rate = _rates[_selectedRateIndex!];
    final cost = (rate['cost'] as num?)?.toInt() ?? 12000;
    final courier = (rate['courier'] ?? 'jne').toString();
    final service = (rate['service'] ?? 'REG').toString();
    final etd = (rate['etd'] ?? '1-2 hari').toString();
    final weight = int.tryParse(_weightController.text.trim()) ?? 500;

    setState(() => _isSubmittingShipment = true);

    final response = await ApiService.createShipment(
      itemName: _itemController.text.trim().isEmpty
          ? 'Kartu Fisik Xema Member'
          : _itemController.text.trim(),
      courier: courier,
      service: service,
      originCity: _originController.text.trim(),
      destinationCity: _destinationController.text.trim(),
      destinationAddress: _addressController.text.trim(),
      latitude: _latitude,
      longitude: _longitude,
      weightGram: weight,
      shippingCost: cost,
      etd: etd,
    );

    if (!mounted) return;
    setState(() => _isSubmittingShipment = false);

    final shipment = response?['shipment'] as Map<String, dynamic>?;
    final resi = shipment?['tracking_number']?.toString() ??
        '${courier.toUpperCase()}-XM-${DateTime.now().millisecondsSinceEpoch % 1000000}';

    WalletService.recordLocalTransactionOnly(
      title: 'Ekspedisi ${courier.toUpperCase()} ($service)\n$resi',
      totalAmount: cost,
      deductWallet: true,
    );

    await _loadShipments();
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.local_shipping_rounded, color: Color(0xFFCA31FF)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pengiriman Dibuat!',
                style: GoogleFonts.robotoSlab(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Nomor Resi: $resi\n'
          'Kurir: ${courier.toUpperCase()} $service ($etd)\n'
          'Ongkir: Rp ${WalletService.formatRupiah(cost)}\n'
          'Koordinat Peta: ${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)}',
          style: GoogleFonts.poppins(fontSize: 13, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFCA31FF),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _tabController.animateTo(1);
            },
            child: const Text('Lihat Resi Saya'),
          ),
        ],
      ),
    );
  }

  void _showNotice(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor:
            isError ? const Color(0xFFC62828) : const Color(0xFF52086B),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F1FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFD373FC),
        foregroundColor: const Color(0xFF52086B),
        elevation: 0,
        title: Text(
          'Ekspedisi & Peta Lokasi',
          style: GoogleFonts.robotoSlab(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF52086B),
          unselectedLabelColor: const Color(0xFF52086B).withValues(alpha: 0.65),
          indicatorColor: const Color(0xFF52086B),
          tabs: const [
            Tab(icon: Icon(Icons.local_shipping_outlined), text: 'Kirim & Ongkir'),
            Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Daftar Resi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCreateShipmentTab(),
          _buildShipmentsListTab(),
        ],
      ),
    );
  }

  Widget _buildCreateShipmentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail Pengiriman Kartu / Paket',
                  style: GoogleFonts.robotoSlab(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1C0823),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _itemController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Barang',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _originController,
                        decoration: const InputDecoration(
                          labelText: 'Kota Asal',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _destinationController,
                        decoration: const InputDecoration(
                          labelText: 'Kota Tujuan',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Lengkap Tujuan',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _weightController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Berat (gram)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: _isLoadingRates ? null : _checkRates,
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Cek Ongkir'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF52086B),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(125, 44),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F0FD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD373FC)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, color: Color(0xFFCA31FF)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Titik Maps: ${_latitude.toStringAsFixed(4)}, ${_longitude.toStringAsFixed(4)}',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF1C0823),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _pickLocationOnMap,
                        child: Text(
                          'Pilih di Peta',
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF772096),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Pilih Kurir Ekspedisi',
            style: GoogleFonts.robotoSlab(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1C0823),
            ),
          ),
          const SizedBox(height: 8),
          if (_isLoadingRates)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: Color(0xFFCA31FF)),
              ),
            )
          else
            ...List.generate(_rates.length, (idx) {
              final rate = _rates[idx];
              final isSelected = _selectedRateIndex == idx;
              final cost = (rate['cost'] as num?)?.toInt() ?? 0;
              return GestureDetector(
                onTap: () => setState(() => _selectedRateIndex = idx),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFF9F0FD) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFFCA31FF)
                          : const Color(0xFFE0E0E0),
                      width: isSelected ? 1.8 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFF52086B),
                        radius: 20,
                        child: Text(
                          (rate['courier'] ?? 'EXP').toString().toUpperCase(),
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${rate['courier'].toString().toUpperCase()} - ${rate['service']}',
                              style: GoogleFonts.robotoSlab(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Estimasi tiba: ${rate['etd']}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: const Color(0xFF666666),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Rp ${WalletService.formatRupiah(cost)}',
                        style: GoogleFonts.robotoSlab(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF772096),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isSubmittingShipment ? null : _submitShipment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFCA31FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: Text(
                _isSubmittingShipment
                    ? 'Membuat Resi Pengiriman...'
                    : 'Buat Pengiriman & Simpan Resi',
                style: GoogleFonts.robotoSlab(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShipmentsListTab() {
    if (_isLoadingShipments) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFCA31FF)),
      );
    }
    if (_myShipments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                size: 56,
                color: Color(0xFFB388FF),
              ),
              const SizedBox(height: 12),
              Text(
                'Belum ada riwayat pengiriman ekspedisi.\nBuat pengiriman di tab sebelah kiri!',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadShipments,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _myShipments.length,
        itemBuilder: (context, idx) {
          final s = _myShipments[idx];
          final lat = double.tryParse('${s['latitude'] ?? ''}') ?? -6.2088;
          final lng = double.tryParse('${s['longitude'] ?? ''}') ?? 106.8456;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x10000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      (s['tracking_number'] ?? '-').toString(),
                      style: GoogleFonts.robotoSlab(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF52086B),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3E5F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${(s['courier'] ?? '').toString().toUpperCase()} ${s['service'] ?? ''}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF772096),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${s['item_name'] ?? 'Paket'} · ${s['origin_city'] ?? ''} → ${s['destination_city'] ?? ''}',
                  style: GoogleFonts.poppins(fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  (s['destination_address'] ?? '').toString(),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFF666666),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rp ${WalletService.formatRupiah((s['shipping_cost'] as num?) ?? 0)}',
                      style: GoogleFonts.robotoSlab(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MapPickerScreen(
                              initialLat: lat,
                              initialLng: lng,
                              title: 'Lokasi Tujuan Pengiriman',
                              viewOnly: true,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Lihat Peta'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
