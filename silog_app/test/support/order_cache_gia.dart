import 'package:silog_app/data/order_repository.dart';
import 'package:silog_app/model/order.dart';

// Dùng riêng cho widget test: không mang Future của database từ đồng hồ
// thật vào đồng hồ giả lập của Flutter. Repository thật có bộ kiểm tra riêng.
class OrderCacheGia extends OrderRepository {
  List<Order> _data = [];

  @override
  Future<void> simpanSemua(List<Order> daftar) async => _data = List.of(daftar);

  @override
  Future<List<Order>> ambilSemua() async => List.of(_data);
}
