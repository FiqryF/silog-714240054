import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/stok_repository.dart';

class PindaiPage extends StatefulWidget {
  const PindaiPage({super.key, required this.kodeGudang});

  final String kodeGudang;

  @override
  State<PindaiPage> createState() => _PindaiPageState();
}

class _PindaiPageState extends State<PindaiPage> {
  final MobileScannerController _kontrol = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
  );

  final List<String> _hasilPindai = [];
  DateTime _terakhir = DateTime.fromMillisecondsSinceEpoch(0);
  bool _menyimpan = false;

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  Future<void> _onDeteksi(BarcodeCapture capture) async {
    if (!mounted || _menyimpan || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final sekarang = DateTime.now();
    if (sekarang.difference(_terakhir) < const Duration(milliseconds: 800)) {
      return; // peredam pengulangan
    }
    _terakhir = sekarang;

    final barangTerpindai = <String, String>{};
    for (final barcode in capture.barcodes) {
      final nilai = barcode.rawValue?.trim() ?? '';
      final bagian = nilai.split(';');
      final kode = bagian.first.trim().toUpperCase();
      if (kode.isEmpty || _hasilPindai.contains(kode)) continue;
      final nama = bagian.length > 1 ? bagian[1].trim() : '';
      barangTerpindai.putIfAbsent(kode, () => nama.isEmpty ? kode : nama);
    }
    if (barangTerpindai.isEmpty) return;

    setState(() => _menyimpan = true);
    try {
      await StokRepository.instance.tambahDariPindai(
        widget.kodeGudang,
        barangTerpindai,
      );
      if (!mounted) return;
      setState(() => _hasilPindai.insertAll(0, barangTerpindai.keys));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${barangTerpindai.length} unit masuk ke stok')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stok gagal disimpan. Coba pindai lagi.')),
      );
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pindai Kode Barang'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _kontrol.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _kontrol.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: MobileScanner(
              controller: _kontrol,
              onDetect: _onDeteksi,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Kamera tidak dapat diakses.\n'
                    'Pastikan izin kamera telah diberikan pada browser.\n'
                    '(${error.errorCode})',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Gudang ${widget.kodeGudang} · ${_hasilPindai.length} unit masuk',
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _hasilPindai.length,
              itemBuilder: (context, i) => ListTile(
                leading: const Icon(Icons.qr_code_2),
                title: Text(_hasilPindai[i]),
                subtitle: Text(
                  'Urutan bongkar muat ke-${_hasilPindai.length - i}',
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _menyimpan ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.check),
        label: const Text('Selesai'),
      ),
    );
  }
}
