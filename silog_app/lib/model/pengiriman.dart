import 'dart:typed_data';

import 'barang.dart';
import 'gudang.dart';
import 'pelanggan.dart';

class Pengiriman {
  final String resi;
  final Gudang asal;
  final String kotaTujuan;
  final Barang barang;
  final Pelanggan pelanggan;
  final int jumlah;
  final DateTime tanggalKirim;

  String _status;
  ({double latitude, double longitude, double ketelitian})? lokasiTerima;
  Uint8List? fotoBuktiTerima;

  Pengiriman({
    required this.resi,
    required this.asal,
    required this.kotaTujuan,
    required this.barang,
    required this.pelanggan,
    required this.jumlah,
    required this.tanggalKirim,
    this._status = 'Draft',
  });

  /// Konstruktor bernama untuk pengiriman yang baru didaftarkan hari ini.
  Pengiriman.baru({
    required this.resi,
    required this.asal,
    required this.kotaTujuan,
    required this.barang,
    required this.pelanggan,
    required this.jumlah,
  }) : tanggalKirim = DateTime.now(),
       _status = 'Menunggu Pickup';

  String get status => _status;

  double get nilaiBarang => barang.nilaiTotal(jumlah);

  void ubahStatus(String statusBaru) {
    const urutan = [
      'Draft',
      'Menunggu Pickup',
      'Dalam Perjalanan',
      'Tiba di Kota Tujuan',
      'Diterima',
    ];

    if (!urutan.contains(statusBaru)) {
      throw ArgumentError('Status $statusBaru tidak dikenal');
    }

    if (urutan.indexOf(statusBaru) < urutan.indexOf(_status)) {
      throw StateError(
        'Status tidak dapat mundur dari $_status ke $statusBaru',
      );
    }

    _status = statusBaru;
  }

  @override
  String toString() =>
      '$resi | ${barang.nama} x$jumlah | '
      '${asal.kota} -> $kotaTujuan | '
      'Pelanggan: ${pelanggan.nama} | '
      'Alamat: ${pelanggan.alamatRingkas()} | '
      '$_status';
}
