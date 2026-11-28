import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../model/order.dart';
import 'order_repository.dart';

class GagalApi implements Exception {
  final String pesan;
  final int? kode;

  const GagalApi(this.pesan, {this.kode});

  @override
  String toString() => pesan;
}

class OrderApi {
  static const _batasWaktu = Duration(seconds: 12);
  static const _headers = {'Content-Type': 'application/json; charset=UTF-8'};

  final String basis;
  final http.Client _client;
  final OrderRepository _cache;
  String? pesanPeringatan;

  OrderApi({
    http.Client? client,
    OrderRepository? cache,
    this.basis = 'https://jsonplaceholder.typicode.com',
  }) : _client = client ?? http.Client(),
       _cache = cache ?? OrderRepository.instance;

  Future<T> _jalankan<T>(Future<T> Function() aksi) async {
    try {
      return await aksi();
    } on SocketException {
      throw const GagalApi('Tidak ada koneksi internet');
    } on http.ClientException {
      throw const GagalApi(
        'Tidak dapat terhubung ke server, periksa koneksi Anda',
      );
    } on TimeoutException {
      throw const GagalApi('Waktu tunggu habis, periksa jaringan Anda');
    } on FormatException {
      throw const GagalApi('Format data dari server tidak sesuai');
    } on TypeError {
      throw const GagalApi('Format data dari server tidak sesuai');
    }
  }

  void _cekStatus(http.Response res, List<int> diterima, String pesan) {
    debugPrint(
      '${res.request?.method ?? 'HTTP'} ${res.request?.url.path ?? '/posts'}: HTTP ${res.statusCode}',
    );
    if (diterima.contains(res.statusCode)) return;
    if (res.statusCode == 404) {
      throw const GagalApi('Data order tidak ditemukan', kode: 404);
    }
    if (res.statusCode >= 500) {
      throw GagalApi(
        'Server sedang bermasalah, coba beberapa saat lagi',
        kode: res.statusCode,
      );
    }
    throw GagalApi(pesan, kode: res.statusCode);
  }

  Future<List<Order>> ambilDaftar({int limit = 10}) => _jalankan(() async {
    final res = await _client
        .get(Uri.parse('$basis/posts?_limit=$limit'))
        .timeout(_batasWaktu);
    _cekStatus(res, [200], 'Permintaan ditolak server');
    final data = jsonDecode(res.body) as List<dynamic>;
    return data.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  });

  Future<List<Order>> ambilDenganCadangan({int limit = 10}) async {
    pesanPeringatan = null;
    try {
      final daring = await ambilDaftar(limit: limit);
      try {
        await _cache.simpanSemua(daring);
      } catch (_) {
        pesanPeringatan =
            'Data terbaru tampil, tetapi salinan lokal gagal disimpan.';
      }
      return daring;
    } on GagalApi catch (e) {
      List<Order> lokal;
      try {
        lokal = await _cache.ambilSemua();
      } catch (_) {
        throw e;
      }
      if (lokal.isEmpty) rethrow;
      pesanPeringatan =
          'Menampilkan data tersimpan yang mungkin belum terbaru. $e';
      return lokal;
    }
  }

  Future<Order> kirimOrder(Order order) => _jalankan(() async {
    final res = await _client
        .post(
          Uri.parse('$basis/posts'),
          headers: _headers,
          body: jsonEncode(order.toJson()),
        )
        .timeout(_batasWaktu);
    _cekStatus(res, [200, 201], 'Gagal mengirim order');
    final hasil = Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    debugPrint('POST order: HTTP ${res.statusCode}, id ${hasil.id}');
    return hasil;
  });

  Future<Order> perbaruiOrder(Order order) => _jalankan(() async {
    final id = order.id;
    if (id == null || id <= 0) {
      throw const GagalApi('ID order harus diisi untuk memperbarui data');
    }
    final res = await _client
        .put(
          Uri.parse('$basis/posts/$id'),
          headers: _headers,
          body: jsonEncode({'id': id, ...order.toJson()}),
        )
        .timeout(_batasWaktu);
    _cekStatus(res, [200], 'Gagal memperbarui order');
    final hasil = Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    debugPrint('PUT order: HTTP ${res.statusCode}, id ${hasil.id}');
    return hasil;
  });

  Future<void> hapusOrder(int id) => _jalankan(() async {
    if (id <= 0) throw const GagalApi('ID order tidak valid');
    final res = await _client
        .delete(Uri.parse('$basis/posts/$id'))
        .timeout(_batasWaktu);
    _cekStatus(res, [200, 204], 'Gagal menghapus order');
    debugPrint('DELETE order: HTTP ${res.statusCode}, id $id');
  });

  void tutup() => _client.close();
}
