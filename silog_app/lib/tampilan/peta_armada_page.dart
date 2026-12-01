import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

TileLayer _ubinPeta() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'id.ac.ulbi.silog',
);

class PetaSerahTerima extends StatelessWidget {
  const PetaSerahTerima({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.resi,
  });

  final double latitude;
  final double longitude;
  final String resi;

  @override
  Widget build(BuildContext context) {
    final titik = LatLng(latitude, longitude);
    return SizedBox(
      height: 240,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: titik,
          initialZoom: 16,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.none,
          ),
        ),
        children: [
          _ubinPeta(),
          MarkerLayer(
            markers: [
              Marker(
                point: titik,
                width: 44,
                height: 44,
                alignment: Alignment.topCenter,
                child: Icon(
                  Icons.place,
                  color: Colors.red,
                  size: 40,
                  semanticLabel: 'Titik serah terima $resi',
                ),
              ),
            ],
          ),
          SimpleAttributionLayer.singleLink(
            text: '© OpenStreetMap contributors',
          ),
        ],
      ),
    );
  }
}

class PetaArmadaPage extends StatefulWidget {
  const PetaArmadaPage({
    super.key,
    this.daftarPengiriman = const [],
  });

  final List<Pengiriman> daftarPengiriman;

  @override
  State<PetaArmadaPage> createState() => _PetaArmadaPageState();
}

class _PetaArmadaPageState extends State<PetaArmadaPage> {
  final _layanan = LayananLokasi();
  final _peta = MapController();

  // Titik acuan: Gudang Utama Bandung
  static const _gudang = LatLng(-6.8842, 107.5731);

  LatLng? _posisiSaya;
  String? _pesanError;
  double? _ketelitian;
  bool _membaca = false;

  @override
  void dispose() {
    _peta.dispose();
    super.dispose();
  }

  Future<void> _bacaPosisi() async {
    if (_membaca) return;
    setState(() {
      _pesanError = null;
      _membaca = true;
    });
    try {
      final Position p = await _layanan.posisiSekarang();
      if (!mounted) return;
      final titik = LatLng(p.latitude, p.longitude);
      setState(() {
        _posisiSaya = titik;
        _ketelitian = p.accuracy;
      });
      _peta.move(titik, 14);
    } on LokasiDitolak catch (e) {
      if (!mounted) return;
      setState(() => _pesanError = e.pesan);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pesanError = 'Gagal membaca lokasi: $e');
    } finally {
      if (mounted) setState(() => _membaca = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titikTerima = {
      for (final pengiriman in widget.daftarPengiriman)
        if (pengiriman.lokasiTerima case final lokasi?)
          pengiriman.resi: LatLng(lokasi.latitude, lokasi.longitude),
    };
    final jarak = _posisiSaya == null
        ? null
        : _layanan.jarakMeter(
            _gudang.latitude,
            _gudang.longitude,
            _posisiSaya!.latitude,
            _posisiSaya!.longitude,
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Posisi Armada')),
      body: Column(
        children: [
          if (_pesanError != null)
            Container(
              width: double.infinity,
              color: Colors.red.shade50,
              padding: const EdgeInsets.all(12),
              child: Text(
                _pesanError!,
                style: TextStyle(color: Colors.red.shade900),
              ),
            ),
          Expanded(
            child: FlutterMap(
              mapController: _peta,
              options: MapOptions(
                initialCenter: _gudang,
                initialZoom: 12,
                initialCameraFit: titikTerima.isEmpty
                    ? null
                    : CameraFit.coordinates(
                        coordinates: [_gudang, ...titikTerima.values],
                        padding: const EdgeInsets.all(48),
                        maxZoom: 14,
                      ),
              ),
              children: [
                _ubinPeta(),
                MarkerLayer(
                  markers: [
                    const Marker(
                      point: _gudang,
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.warehouse,
                        size: 36,
                        color: Colors.brown,
                      ),
                    ),
                    if (_posisiSaya != null)
                      Marker(
                        point: _posisiSaya!,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.local_shipping,
                          size: 36,
                          color: Colors.indigo,
                        ),
                      ),
                  ],
                ),
                if (_posisiSaya != null)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [_gudang, _posisiSaya!],
                        strokeWidth: 3,
                        color: Colors.indigo,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    for (final titik in titikTerima.entries)
                      Marker(
                        point: titik.value,
                        width: 44,
                        height: 44,
                        child: Tooltip(
                          message: 'Serah terima ${titik.key}',
                          child: const Icon(
                            Icons.place,
                            color: Colors.red,
                            size: 36,
                          ),
                        ),
                      ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap contributors',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (titikTerima.isNotEmpty) ...[
                  Text(
                    '${titikTerima.length} titik serah terima (penanda merah)',
                  ),
                  const SizedBox(height: 8),
                ],
                if (_posisiSaya != null) ...[
                  Text(
                    'Koordinat: ${_posisiSaya!.latitude.toStringAsFixed(6)}, '
                    '${_posisiSaya!.longitude.toStringAsFixed(6)}',
                  ),
                  Text('Ketelitian: ${_ketelitian?.toStringAsFixed(0)} meter'),
                  Text(
                    'Jarak dari gudang: '
                    '${(jarak! / 1000).toStringAsFixed(2)} km',
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _membaca ? null : _bacaPosisi,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _membaca ? 'Membaca posisi...' : 'Baca Posisi Saya',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
