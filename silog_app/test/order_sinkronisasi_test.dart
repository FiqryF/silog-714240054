import 'dart:async';

import 'support/order_cache_gia.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:silog_app/data/order_api.dart';
import 'package:silog_app/data/order_repository.dart';
import 'package:silog_app/model/order.dart';
import 'package:silog_app/tampilan/order_page.dart';

const order = Order(
  id: 1,
  idPelanggan: 7,
  judul: 'Bandung - Surabaya',
  keterangan: '3 koli',
);
const kedua = Order(
  id: 2,
  idPelanggan: 8,
  judul: 'Jakarta - Medan',
  keterangan: '2 koli',
);

void main() {
  late Database db;
  late OrderRepository cache;
  setUp(() async {
    db = await newDatabaseFactoryMemory().openDatabase('sinkronisasi.db');
    cache = OrderRepository(database: db);
  });
  tearDown(() => db.close());

  OrderApi buatApi(Future<http.Response> Function(http.Request) handler) =>
      OrderApi(client: MockClient(handler), cache: cache);

  test(
    'cache menyimpan id, urutan dan mengganti seluruh salinan lama',
    () async {
      await cache.simpanSemua([kedua, order]);
      expect((await cache.ambilSemua()).map((e) => e.id), [2, 1]);
      await cache.simpanSemua([order]);
      expect((await cache.ambilSemua()).single.id, 1);
      await cache.simpanSemua([]);
      expect(await cache.ambilSemua(), isEmpty);
    },
  );

  test(
    'online tersimpan, offline memakai cache, lalu pulih menghapus peringatan',
    () async {
      var online = true;
      final api = buatApi((_) async {
        if (!online) throw const SocketException('offline');
        return http.Response(
          jsonEncode([
            {'id': order.id, ...order.toJson()},
          ]),
          200,
        );
      });
      addTearDown(api.tutup);
      await api.ambilDenganCadangan();
      expect((await cache.ambilSemua()).single.judul, order.judul);
      expect(api.pesanPeringatan, isNull);
      online = false;
      expect((await api.ambilDenganCadangan()).single.id, 1);
      expect(api.pesanPeringatan, contains('mungkin belum terbaru'));
      expect(api.pesanPeringatan, contains('Tidak ada koneksi internet'));
      online = true;
      await api.ambilDenganCadangan();
      expect(api.pesanPeringatan, isNull);
    },
  );

  test('cache kosong mempertahankan error jaringan asli', () async {
    final api = buatApi((_) async => throw const SocketException('offline'));
    addTearDown(api.tutup);
    await expectLater(
      api.ambilDenganCadangan(),
      throwsA(
        isA<GagalApi>().having(
          (e) => e.pesan,
          'pesan',
          'Tidak ada koneksi internet',
        ),
      ),
    );
  });

  test('data daring tetap tampil jika penyimpanan lokal gagal', () async {
    final closed = await newDatabaseFactoryMemory().openDatabase('closed.db');
    await closed.close();
    final api = OrderApi(
      cache: OrderRepository(database: closed),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode([
            {'id': 1, ...order.toJson()},
          ]),
          200,
        ),
      ),
    );
    addTearDown(api.tutup);
    expect((await api.ambilDenganCadangan()).single.id, 1);
    expect(api.pesanPeringatan, contains('gagal disimpan'));
  });

  test('PUT memvalidasi endpoint, header, body dan id hasil', () async {
    final api = buatApi((req) async {
      expect(req.method, 'PUT');
      expect(req.url.path, '/posts/1');
      expect(req.headers['content-type'], contains('application/json'));
      expect(jsonDecode(req.body), {'id': 1, ...order.toJson()});
      return http.Response(req.body, 200);
    });
    addTearDown(api.tutup);
    expect((await api.perbaruiOrder(order)).id, 1);
  });

  for (final status in [200, 204]) {
    test('DELETE menerima HTTP $status tanpa mengurai badan kosong', () async {
      final api = buatApi((req) async {
        expect(req.method, 'DELETE');
        expect(req.url.path, '/posts/1');
        expect(req.body, isEmpty);
        return http.Response('', status);
      });
      addTearDown(api.tutup);
      await api.hapusOrder(1);
    });
  }

  for (final status in [400, 404, 500]) {
    test('PUT dan DELETE menangani HTTP $status', () async {
      final api = buatApi((_) async => http.Response('', status));
      addTearDown(api.tutup);
      final gagal = isA<GagalApi>().having((e) => e.kode, 'kode', status);
      await expectLater(api.perbaruiOrder(order), throwsA(gagal));
      await expectLater(api.hapusOrder(1), throwsA(gagal));
    });
  }

  for (final error in [
    const SocketException('offline'),
    http.ClientException('offline'),
  ]) {
    test('PUT dan DELETE menangani ${error.runtimeType}', () async {
      final api = buatApi((_) async => throw error);
      addTearDown(api.tutup);
      await expectLater(api.perbaruiOrder(order), throwsA(isA<GagalApi>()));
      await expectLater(api.hapusOrder(1), throwsA(isA<GagalApi>()));
    });
  }

  test('PUT menolak respons dengan struktur JSON salah', () async {
    final api = buatApi((_) async => http.Response('[]', 200));
    addTearDown(api.tutup);
    await expectLater(api.perbaruiOrder(order), throwsA(isA<GagalApi>()));
  });

  test('ID tidak valid ditolak sebelum mengirim jaringan', () async {
    final api = buatApi(
      (_) async => throw StateError('Tidak boleh ada request'),
    );
    addTearDown(api.tutup);
    await expectLater(
      api.perbaruiOrder(const Order(idPelanggan: 1, judul: '', keterangan: '')),
      throwsA(isA<GagalApi>()),
    );
    await expectLater(api.hapusOrder(0), throwsA(isA<GagalApi>()));
  });

  testWidgets('PUT dan DELETE dibatasi 12 detik', (tester) async {
    final api = buatApi((_) => Completer<http.Response>().future);
    addTearDown(api.tutup);
    final put = expectLater(api.perbaruiOrder(order), throwsA(isA<GagalApi>()));
    final hapus = expectLater(api.hapusOrder(1), throwsA(isA<GagalApi>()));
    await tester.pump(const Duration(seconds: 13));
    await Future.wait([put, hapus]);
  });

  for (final width in [400.0, 1280.0]) {
    testWidgets('pencarian lokal, cache offline dan pulih pada lebar $width', (
      tester,
    ) async {
      cache = OrderCacheGia();
      tester.view.physicalSize = Size(width, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var jumlahRequest = 0;
      var online = true;
      final api = buatApi((_) async {
        jumlahRequest++;
        if (!online) throw http.ClientException('offline');
        return http.Response(
          jsonEncode([
            for (final o in [order, kedua]) {'id': o.id, ...o.toJson()},
          ]),
          200,
        );
      });
      await tester.pumpWidget(MaterialApp(home: OrderPage(api: api)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  SURABAYA  ');
      await tester.pumpAndSettle();
      expect(find.text(order.judul), findsOneWidget);
      expect(find.text(kedua.judul), findsNothing);
      expect(jumlahRequest, 1);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(
        find.text('Tidak ada order yang cocok dengan pencarian'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(find.text(kedua.judul), findsOneWidget);
      online = false;
      await tester.tap(find.byTooltip('Muat ulang order'));
      await tester.pumpAndSettle();
      expect(find.textContaining('mungkin belum terbaru'), findsOneWidget);
      expect(find.text(order.judul), findsOneWidget);
      online = true;
      await tester.tap(find.byTooltip('Muat ulang order'));
      await tester.pumpAndSettle();
      expect(find.textContaining('mungkin belum terbaru'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
