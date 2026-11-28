import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart';

import '../model/order.dart';

class OrderRepository {
  static final instance = OrderRepository();

  OrderRepository({Database? database})
    : _pembukaan = database == null ? null : Future.value(database);

  Future<Database>? _pembukaan;
  final _store = intMapStoreFactory.store('order');

  Future<Database> get _database => _pembukaan ??= _bukaDatabase();

  Future<Database> _bukaDatabase() async {
    try {
      if (kIsWeb) {
        return await databaseFactoryWeb.openDatabase('silog_order.db');
      }
      final dir = await getApplicationDocumentsDirectory();
      return await databaseFactoryIo.openDatabase('${dir.path}/silog_order.db');
    } catch (_) {
      _pembukaan = null;
      rethrow;
    }
  }

  Future<void> simpanSemua(List<Order> daftar) async {
    final db = await _database;
    await db.transaction((txn) async {
      await _store.delete(txn);
      await _store.addAll(txn, [
        for (final order in daftar) {'id': order.id, ...order.toJson()},
      ]);
    });
  }

  Future<List<Order>> ambilSemua() async {
    final db = await _database;
    final records = await _store.find(db);
    return records.map((record) => Order.fromJson(record.value)).toList();
  }
}
