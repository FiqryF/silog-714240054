import 'package:flutter/material.dart';

import '../data/order_api.dart';
import '../data/order_contoh.dart';
import '../model/order.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key, this.api});

  final OrderApi? api;

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  late final OrderApi _api;
  late Future<List<Order>> _future;
  bool _mengirim = false;
  final _pencarian = TextEditingController();
  String _kataKunci = '';

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? OrderApi();
    _future = _api.ambilDenganCadangan();
  }

  @override
  void dispose() {
    _api.tutup();
    _pencarian.dispose();
    super.dispose();
  }

  Future<void> _muatUlang() async {
    final future = _api.ambilDenganCadangan();
    setState(() {
      _future = future;
    });
    // Tunggu permintaan selesai agar indikator tarik-untuk-refresh tetap tampil.
    // FutureBuilder menampilkan pesan kesalahan jika pemuatan gagal.
    try {
      await future;
    } on GagalApi {
      // Kesalahan ditangani oleh FutureBuilder.
    }
  }

  Future<void> _kirimContoh() async {
    if (_mengirim) return;
    setState(() => _mengirim = true);
    try {
      final hasil = await _api.kirimOrder(
        const Order(
          idPelanggan: 7,
          judul: 'Order pengiriman Bandung - Surabaya',
          keterangan: '3 koli, berat total 42 kg, layanan reguler',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order terkirim dengan id ${hasil.id}')),
      );
    } on GagalApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order dari Layanan Web'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang order',
            onPressed: _muatUlang,
          ),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final semua = (snapshot.data ?? [])
              .map(tampilkanSebagaiPengiriman)
              .toList();
          final data = semua
              .where((order) => order.judul.toLowerCase().contains(_kataKunci))
              .toList();
          final peringatan = _api.pesanPeringatan;
          return Column(
            children: [
              if (peringatan != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline),
                      const SizedBox(width: 12),
                      Expanded(child: Text(peringatan)),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _pencarian,
                  decoration: InputDecoration(
                    labelText: 'Cari judul order',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: _pencarian.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _pencarian.clear();
                              setState(() => _kataKunci = '');
                            },
                          ),
                  ),
                  onChanged: (value) =>
                      setState(() => _kataKunci = value.trim().toLowerCase()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Data contoh pengiriman SiLog',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Expanded(child: _daftarOrder(semua, data)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _mengirim ? null : _kirimContoh,
        icon: _mengirim
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.cloud_upload),
        label: Text(_mengirim ? 'Mengirim...' : 'Kirim Order'),
      ),
    );
  }

  Widget _daftarOrder(List<Order> semua, List<Order> data) {
    if (data.isEmpty) {
      return Center(
        child: Text(
          semua.isEmpty
              ? 'Belum ada order yang tercatat'
              : 'Tidak ada order yang cocok dengan pencarian',
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _muatUlang,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: data.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final o = data[i];
          return ListTile(
            leading: CircleAvatar(child: Text('${o.id}')),
            title: Text(o.judul, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              o.keterangan,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text('Plg ${o.idPelanggan}'),
          );
        },
      ),
    );
  }
}
