
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';
import 'peta_armada_page.dart';

String formatRupiah(double nilai) {
  final angka = nilai.toStringAsFixed(0);

  return 'Rp${angka.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]}.',
  )}';
}

class DetailPengirimanPage extends StatefulWidget {
  final Pengiriman pengiriman;

  const DetailPengirimanPage({
    super.key,
    required this.pengiriman,
  });

  @override
  State<DetailPengirimanPage> createState() => _DetailPengirimanPageState();
}

class _DetailPengirimanPageState extends State<DetailPengirimanPage> {
  Pengiriman get pengiriman => widget.pengiriman;
  final _kunciPeta = GlobalKey();
  bool _mencatatLokasi = false;
  bool _mengambilFoto = false;

  Future<void> _tandaiDiterima() async {
    if (_mencatatLokasi || pengiriman.status == 'Diterima') return;
    setState(() => _mencatatLokasi = true);
    try {
      final posisi = await LayananLokasi().posisiSekarang();
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      setState(() {
        pengiriman.ubahStatus('Diterima');
        pengiriman.lokasiTerima = (
          latitude: posisi.latitude,
          longitude: posisi.longitude,
          ketelitian: posisi.accuracy,
        );
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final konteksPeta = _kunciPeta.currentContext;
        if (!mounted || konteksPeta == null) return;
        Scrollable.ensureVisible(
          konteksPeta,
          duration: const Duration(milliseconds: 250),
          alignment: 0.12,
        );
      });
    } on LokasiDitolak catch (error) {
      _tampilkanPesan(error.pesan);
    } catch (_) {
      _tampilkanPesan('Lokasi gagal dibaca. Coba lagi untuk menandai diterima.');
    } finally {
      if (mounted) setState(() => _mencatatLokasi = false);
    }
  }

  Future<void> _ambilFotoBukti() async {
    if (_mengambilFoto) return;
    setState(() => _mengambilFoto = true);
    try {
      final foto = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
      );
      if (!mounted || foto == null) return;
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      setState(() => pengiriman.fotoBuktiTerima = bytes);
    } catch (_) {
      _tampilkanPesan('Foto gagal diambil. Periksa izin dan ketersediaan kamera.');
    } finally {
      if (mounted) setState(() => _mengambilFoto = false);
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _konfirmasiHapus(
    BuildContext context,
  ) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Pengiriman?'),
          content: Text(
            'Pengiriman ${pengiriman.resi} '
            'akan dihapus dari daftar. '
            'Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (yakin == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  Widget _baris(
    BuildContext context,
    String label,
    String nilai, {
    bool monospace = false,
  }) {
    final skema = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: skema.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            nilai,
            style: TextStyle(
              fontSize: 15,
              fontFamily:
                  monospace ? 'monospace' : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bagian(
    BuildContext context,
    String judul,
    String kode,
    IconData ikon,
    List<Widget> isi,
  ) {
    final skema = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: skema.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: skema.surfaceContainerLow,
            child: Row(
              children: [
                Icon(
                  ikon,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  kode,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 9,
                    color: skema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                for (
                  var i = 0;
                  i < isi.length;
                  i++
                ) ...[
                  if (i > 0)
                    const Divider(height: 1),
                  isi[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tgl = pengiriman.tanggalKirim;
    final skema = Theme.of(context).colorScheme;
    final lokasiTerima = pengiriman.lokasiTerima;
    final fotoBukti = pengiriman.fotoBuktiTerima;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              pengiriman.resi,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 16,
              ),
            ),
            Text(
              'Detail Pengiriman',
              style: TextStyle(
                fontSize: 10,
                color: skema.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(
              right: 16,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            color: skema.primary,
            child: Text(
              'Detail',
              style: TextStyle(
                fontSize: 11,
                color: skema.onPrimary,
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                _bagian(
                  context,
                  'INFORMASI PENGIRIMAN',
                  'LOG-INFO',
                  Icons.local_shipping_outlined,
                  [
                    _baris(
                      context,
                      'Nomor Resi',
                      pengiriman.resi,
                      monospace: true,
                    ),
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status',
                            style: TextStyle(
                              fontSize: 12,
                              color: skema.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: skema.surfaceContainerHigh,
                              border: Border.all(
                                color: skema.outline,
                              ),
                            ),
                            child: Text(
                              pengiriman.status,
                              style: const TextStyle(
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _baris(
                      context,
                      'Gudang Asal',
                      pengiriman.asal.nama,
                    ),
                    _baris(
                      context,
                      'Kota Tujuan',
                      pengiriman.kotaTujuan,
                    ),
                    _baris(
                      context,
                      'Tanggal Kirim',
                      '${tgl.day}/${tgl.month}/${tgl.year}',
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                _bagian(
                  context,
                  'RINCIAN BARANG',
                  'ITEM-INFO',
                  Icons.inventory_2_outlined,
                  [
                    _baris(
                      context,
                      'Kode Barang',
                      pengiriman.barang.kode,
                      monospace: true,
                    ),
                    _baris(
                      context,
                      'Nama Barang',
                      pengiriman.barang.nama,
                    ),
                    _baris(
                      context,
                      'Jumlah',
                      '${pengiriman.jumlah} '
                      '${pengiriman.barang.satuan}',
                    ),
                    _baris(
                      context,
                      'Nilai Barang',
                      formatRupiah(
                        pengiriman.nilaiBarang,
                      ),
                      monospace: true,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                if (pengiriman.status != 'Diterima')
                  OutlinedButton.icon(
                    onPressed: _mencatatLokasi ? null : _tandaiDiterima,
                    icon: const Icon(Icons.location_on_outlined),
                    label: Text(
                      _mencatatLokasi ? 'Membaca lokasi...' : 'Tandai Diterima',
                    ),
                  ),
                if (lokasiTerima != null) ...[
                  _baris(
                    context,
                    'Lokasi Serah Terima',
                    '${lokasiTerima.latitude.toStringAsFixed(6)}, '
                    '${lokasiTerima.longitude.toStringAsFixed(6)}\n'
                    'Ketelitian: ${lokasiTerima.ketelitian.toStringAsFixed(0)} meter',
                  ),
                  PetaSerahTerima(
                    key: _kunciPeta,
                    latitude: lokasiTerima.latitude,
                    longitude: lokasiTerima.longitude,
                    resi: pengiriman.resi,
                  ),
                ],
                const SizedBox(height: 12),
                if (fotoBukti != null) ...[
                  Image.memory(
                    fotoBukti,
                    height: 200,
                    fit: BoxFit.contain,
                    semanticLabel: 'Foto bukti serah terima',
                    errorBuilder: (context, error, stackTrace) =>
                        const Text('Pratinjau foto tidak dapat ditampilkan.'),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: _mengambilFoto ? null : _ambilFotoBukti,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(fotoBukti == null ? 'Ambil Foto Bukti' : 'Ganti Foto Bukti'),
                ),
                const SizedBox(height: 12),

                OutlinedButton.icon(
                  onPressed: () {
                    _konfirmasiHapus(context);
                  },
                  icon: const Icon(
                    Icons.delete_outline,
                  ),
                  label: const Text(
                    'Hapus Pengiriman',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        skema.error,
                    side: BorderSide(
                      color: skema.error,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(
                    Icons.arrow_back,
                    size: 18,
                  ),
                  label: const Text(
                    'Kembali ke Daftar',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ketuk untuk kembali ke layar '
                  'Daftar Pengiriman',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: skema.onSurfaceVariant,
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
