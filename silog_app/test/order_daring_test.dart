import 'package:flutter_test/flutter_test.dart';
import 'package:silog_app/data/order_api.dart';
import 'package:silog_app/model/order.dart';

void main() {
  test(
    'GET POST PUT DELETE dan alamat keliru pada server asli',
    () async {
      final api = OrderApi();
      final keliru = OrderApi(
        basis: 'https://jsonplaceholder.typicode.com/alamat-keliru',
      );
      addTearDown(api.tutup);
      addTearDown(keliru.tutup);

      final daftar = await api.ambilDaftar();
      expect(daftar, hasLength(10));
      final baru = await api.kirimOrder(
        const Order(
          idPelanggan: 7,
          judul: 'Order pengiriman Bandung - Surabaya',
          keterangan: '3 koli, berat total 42 kg, layanan reguler',
        ),
      );
      expect(baru.id, 101);
      final ubah = await api.perbaruiOrder(
        const Order(
          id: 1,
          idPelanggan: 7,
          judul: 'Order diperbarui',
          keterangan: '4 koli',
        ),
      );
      expect(ubah.id, 1);
      expect(ubah.judul, 'Order diperbarui');
      await api.hapusOrder(1);
      await expectLater(
        keliru.ambilDaftar(),
        throwsA(isA<GagalApi>().having((e) => e.kode, 'kode', 404)),
      );
    },
    skip: !const bool.fromEnvironment('UJI_API_DARING'),
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
