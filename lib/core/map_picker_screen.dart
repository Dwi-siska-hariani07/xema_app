import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PickedMapLocation {
  final double latitude;
  final double longitude;
  final String label;

  const PickedMapLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
  });
}

/// Layar Peta Lokasi interaktif (Maps Picker) dengan koordinat GPS nyata.
class MapPickerScreen extends StatefulWidget {
  final double initialLat;
  final double initialLng;
  final String title;
  final bool viewOnly;

  const MapPickerScreen({
    super.key,
    this.initialLat = -6.2088,
    this.initialLng = 106.8456,
    this.title = 'Pilih Titik Lokasi Peta',
    this.viewOnly = false,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late double _lat;
  late double _lng;
  late String _label;
  late final WebViewController _controller;

  static const List<Map<String, dynamic>> _presetLocations = [
    {'label': 'Jakarta Pusat', 'lat': -6.1865, 'lng': 106.8341},
    {'label': 'Bandung', 'lat': -6.9175, 'lng': 107.6191},
    {'label': 'Surabaya', 'lat': -7.2575, 'lng': 112.7521},
    {'label': 'Yogyakarta', 'lat': -7.7956, 'lng': 110.3695},
    {'label': 'Medan', 'lat': 3.5952, 'lng': 98.6722},
  ];

  @override
  void initState() {
    super.initState();
    _lat = widget.initialLat;
    _lng = widget.initialLng;
    _label = 'Titik Terpilih (${_lat.toStringAsFixed(4)}, ${_lng.toStringAsFixed(4)})';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'LocationChannel',
        onMessageReceived: (message) {
          try {
            final data = jsonDecode(message.message) as Map<String, dynamic>;
            final lat = (data['lat'] as num).toDouble();
            final lng = (data['lng'] as num).toDouble();
            if (mounted) {
              setState(() {
                _lat = lat;
                _lng = lng;
                _label =
                    'Pin Peta (${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})';
              });
            }
          } catch (_) {}
        },
      )
      ..loadHtmlString(_buildLeafletHtml(_lat, _lng));
  }

  String _buildLeafletHtml(double lat, double lng) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    html, body, #map { margin: 0; padding: 0; width: 100%; height: 100%; }
  </style>
</head>
<body>
  <div id="map"></div>
  <script>
    var map = L.map('map').setView([$lat, $lng], 13);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; OpenStreetMap'
    }).addTo(map);
    var marker = L.marker([$lat, $lng]).addTo(map);
    function movePin(lat, lng) {
      marker.setLatLng([lat, lng]);
      map.setView([lat, lng], map.getZoom());
      LocationChannel.postMessage(JSON.stringify({lat: lat, lng: lng}));
    }
    ${widget.viewOnly ? '' : 'map.on("click", function(e) { movePin(e.latlng.lat, e.latlng.lng); });'}
  </script>
</body>
</html>
''';
  }

  void _jumpToPreset(Map<String, dynamic> preset) {
    final lat = preset['lat'] as double;
    final lng = preset['lng'] as double;
    final label = preset['label'] as String;
    setState(() {
      _lat = lat;
      _lng = lng;
      _label = '$label (${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)})';
    });
    _controller.runJavaScript('movePin($lat, $lng);');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF52086B),
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Buka di Google Maps Web',
            icon: const Icon(Icons.map_rounded),
            onPressed: () {
              _controller.loadRequest(
                Uri.parse('https://maps.google.com/?q=$_lat,$_lng'),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!widget.viewOnly)
            Container(
              color: const Color(0xFFF6EEF9),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _presetLocations.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final item = _presetLocations[idx];
                    return ActionChip(
                      label: Text(
                        item['label'] as String,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF52086B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFD373FC)),
                      onPressed: () => _jumpToPreset(item),
                    );
                  },
                ),
              ),
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(14),
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFFCA31FF),
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _label,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF1C0823),
                      ),
                    ),
                  ),
                ],
              ),
              if (!widget.viewOnly) ...[
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                      PickedMapLocation(
                        latitude: _lat,
                        longitude: _lng,
                        label: _label,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFCA31FF),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(23),
                    ),
                  ),
                  child: Text(
                    'Gunakan Titik Lokasi Ini',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
