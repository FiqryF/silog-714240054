import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:silog_app/data/order_api.dart';
import 'package:silog_app/data/order_contoh.dart';
import 'package:silog_app/model/order.dart';
import 'package:silog_app/tampilan/order_page.dart';

import 'support/order_cache_gia.dart';

void main() {
  test('judul dummy dipadankan tanpa mengubah data asli atau id API', () {
    const asli = Order(
      id: 2,
      idPelanggan: 1,
      judul: 'qui est esse',
      keterangan: 'dummy',
    );
    final tampilan = tampilkanSebagaiPengiriman(asli);
    expect(tampilan.judul, contains('Kaos Katun'));
    expect(tampilan.judul, contains('Makassar'));
    expect(tampilan.keterangan, contains('120 kaos'));
    expect(tampilan.id, 2);
    expect(tampilan.idPelanggan, 1);
    expect(asli.judul, 'qui est esse');
    const buatanPengguna = Order(
      id: 2,
      idPelanggan: 7,
      judul: 'Order pelanggan',
      keterangan: 'Fragile',
    );
    expect(tampilkanSebagaiPengiriman(buatanPengguna), same(buatanPengguna));
  });

  testWidgets(
    'pencarian memakai nama pengiriman pada data daring dan cadangan',
    (tester) async {
      var online = true;
      var permintaan = 0;
      final api = OrderApi(
        cache: OrderCacheGia(),
        client: MockClient((_) async {
          permintaan++;
          if (!online) throw http.ClientException('offline');
          return http.Response(
            '[{"id":2,"userId":1,"title":"qui est esse","body":"dummy"}]',
            200,
          );
        }),
      );
      await tester.pumpWidget(MaterialApp(home: OrderPage(api: api)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pengiriman Kaos Katun'), findsOneWidget);
      expect(find.text('qui est esse'), findsNothing);
      await tester.enterText(find.byType(TextField), 'MAKASSAR');
      await tester.pumpAndSettle();
      expect(find.textContaining('Pengiriman Kaos Katun'), findsOneWidget);
      expect(permintaan, 1);
      online = false;
      await tester.tap(find.byTooltip('Muat ulang order'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pengiriman Kaos Katun'), findsOneWidget);
      expect(find.textContaining('mungkin belum terbaru'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
