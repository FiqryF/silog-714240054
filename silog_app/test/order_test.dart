import 'dart:async';

import 'support/order_cache_gia.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:silog_app/data/order_repository.dart';
import 'package:silog_app/data/order_api.dart';
import 'package:silog_app/model/order.dart';
import 'package:silog_app/tampilan/order_page.dart';

const contoh = Order(
  id: 5,
  idPelanggan: 7,
  judul: 'Order pengiriman Bandung - Surabaya',
  keterangan: '3 koli, berat total 42 kg, layanan reguler',
);

void main() {
  late Database db;
  late OrderRepository cache;
  setUp(() async {
    db = await newDatabaseFactoryMemory().openDatabase('order-test.db');
    cache = OrderRepository(database: db);
  });
  tearDown(() => db.close());
  OrderApi buatApi({http.Client? client}) =>
      OrderApi(client: client, cache: cache);

  test('model memetakan JSON dan tidak mengirim id saat membuat order', () {
    final order = Order.fromJson({'id': 5, ...contoh.toJson()});
    expect(order.id, 5);
    expect(order.idPelanggan, 7);
    expect(order.judul, contoh.judul);
    expect(order.keterangan, contoh.keterangan);
    expect(order.toJson(), contoh.toJson());
    expect(order.toJson().containsKey('id'), isFalse);
    expect(order.toString(), 'Order#5 ${contoh.judul}');
    final kosong = Order.fromJson({});
    expect(kosong.id, isNull);
    expect(kosong.idPelanggan, 0);
    expect(kosong.judul, '(tanpa judul)');
    expect(kosong.keterangan, '');
  });

  test('GET memakai endpoint, limit, dan mengurai daftar', () async {
    final api = buatApi(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(
          request.url.toString(),
          'https://jsonplaceholder.typicode.com/posts?_limit=3',
        );
        return http.Response(
          jsonEncode([
            {'id': 5, ...contoh.toJson()},
          ]),
          200,
        );
      }),
    );
    addTearDown(api.tutup);
    final hasil = await api.ambilDaftar(limit: 3);
    expect(hasil.single.id, 5);
    expect(hasil.single.judul, contoh.judul);
  });

  for (final status in [200, 201]) {
    test('POST mengirim JSON dan menerima status $status', () async {
      final api = buatApi(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/posts');
          expect(request.headers['content-type'], contains('application/json'));
          expect(jsonDecode(request.body), contoh.toJson());
          return http.Response(
            jsonEncode({...contoh.toJson(), 'id': 101}),
            status,
          );
        }),
      );
      addTearDown(api.tutup);
      expect((await api.kirimOrder(contoh)).id, 101);
    });
  }

  for (final status in [400, 404, 503]) {
    test('GET dan POST melaporkan status gagal $status', () async {
      final api = buatApi(
        client: MockClient((_) async => http.Response('', status)),
      );
      addTearDown(api.tutup);
      final gagal = isA<GagalApi>().having((e) => e.kode, 'kode', status);
      await expectLater(api.ambilDaftar(), throwsA(gagal));
      await expectLater(api.kirimOrder(contoh), throwsA(gagal));
    });
  }

  for (final body in ['bukan JSON', 'null', '{"id":"salah"}']) {
    test('GET dan POST menangani format respons $body', () async {
      final api = buatApi(
        client: MockClient((_) async => http.Response(body, 200)),
      );
      addTearDown(api.tutup);
      final gagal = isA<GagalApi>().having(
        (e) => e.pesan,
        'pesan',
        'Format data dari server tidak sesuai',
      );
      await expectLater(api.ambilDaftar(), throwsA(gagal));
      await expectLater(api.kirimOrder(contoh), throwsA(gagal));
    });
  }

  for (final error in [
    const SocketException('offline'),
    http.ClientException('offline'),
  ]) {
    test('GET dan POST menangani ${error.runtimeType}', () async {
      final api = buatApi(client: MockClient((_) async => throw error));
      addTearDown(api.tutup);
      await expectLater(api.ambilDaftar(), throwsA(isA<GagalApi>()));
      await expectLater(api.kirimOrder(contoh), throwsA(isA<GagalApi>()));
    });
  }

  testWidgets('permintaan berhenti setelah batas waktu 12 detik', (
    tester,
  ) async {
    final api = buatApi(
      client: MockClient((_) => Completer<http.Response>().future),
    );
    addTearDown(api.tutup);
    final get = expectLater(api.ambilDaftar(), throwsA(isA<GagalApi>()));
    final post = expectLater(api.kirimOrder(contoh), throwsA(isA<GagalApi>()));
    await tester.pump(const Duration(seconds: 13));
    await Future.wait([get, post]);
  });

  for (final width in [400.0, 1280.0]) {
    testWidgets('halaman order memuat, refresh dan POST pada lebar $width', (
      tester,
    ) async {
      cache = OrderCacheGia();
      tester.view.physicalSize = Size(width, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final awal = Completer<http.Response>();
      final kirim = Completer<http.Response>();
      var getCount = 0;
      var postCount = 0;
      final api = buatApi(
        client: MockClient((request) async {
          if (request.method == 'POST') {
            postCount++;
            expect(jsonDecode(request.body), contoh.toJson());
            return kirim.future;
          }
          getCount++;
          if (getCount == 1) return awal.future;
          return http.Response(
            jsonEncode([
              {'id': 5, ...contoh.toJson()},
            ]),
            200,
          );
        }),
      );
      await tester.pumpWidget(MaterialApp(home: OrderPage(api: api)));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      awal.complete(
        http.Response(
          jsonEncode([
            {'id': 5, ...contoh.toJson()},
          ]),
          200,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(contoh.judul), findsOneWidget);
      expect(find.text('Plg 7'), findsOneWidget);
      await tester.tap(find.byTooltip('Muat ulang order'));
      await tester.pumpAndSettle();
      expect(getCount, 2);
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(getCount, 3);
      await tester.tap(find.text('Kirim Order'));
      await tester.pump();
      expect(find.text('Mengirim...'), findsOneWidget);
      await tester.tap(find.text('Mengirim...'));
      await tester.pump();
      expect(postCount, 1);
      kirim.complete(
        http.Response(jsonEncode({...contoh.toJson(), 'id': 101}), 201),
      );
      await tester.pumpAndSettle();
      expect(find.text('Order terkirim dengan id 101'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'halaman menampilkan error, mencoba lagi, kosong dan gagal POST',
    (tester) async {
      cache = OrderCacheGia();
      var getCount = 0;
      final api = buatApi(
        client: MockClient((request) async {
          if (request.method == 'POST') return http.Response('', 500);
          getCount++;
          return getCount == 1
              ? http.Response('', 503)
              : http.Response('[]', 200);
        }),
      );
      await tester.pumpWidget(MaterialApp(home: OrderPage(api: api)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Server sedang bermasalah'), findsOneWidget);
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada order yang tercatat'), findsOneWidget);
      await tester.tap(find.text('Kirim Order'));
      await tester.pumpAndSettle();
      expect(
        find.text('Gagal: Server sedang bermasalah, coba beberapa saat lagi'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
