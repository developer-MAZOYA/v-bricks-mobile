import '../api/api_client.dart';
import '../models/models.dart';

class OrderApi {
  Future<List<Order>> list() async {
    final r = await ApiClient.dio.get('/api/v1/orders');
    return (r.data as List).map((j) => Order.fromJson(j)).toList();
  }

  Future<List<Order>> unpaid() async {
    final r = await ApiClient.dio.get('/api/v1/orders/unpaid');
    return (r.data as List).map((j) => Order.fromJson(j)).toList();
  }

  Future<Order> get(int id) async {
    final r = await ApiClient.dio.get('/api/v1/orders/$id');
    return Order.fromJson(r.data);
  }

  Future<List<OrderItem>> items(int id) async {
    final r = await ApiClient.dio.get('/api/v1/order-items/by-order/$id');
    return (r.data as List).map((j) => OrderItem.fromJson(j)).toList();
  }

  Future<Order> create({
    required int customerId,
    DateTime? orderDate,
    DateTime? deliveryDate,
    String? deliveryAddress,
    int? driverId,
    required List<Map<String, dynamic>> items,
  }) async {
    final r = await ApiClient.dio.post('/api/v1/orders', data: {
      'customerId': customerId,
      if (orderDate != null) 'orderDate': _iso(orderDate),
      if (deliveryDate != null) 'deliveryDate': _iso(deliveryDate),
      if (deliveryAddress != null && deliveryAddress.isNotEmpty) 'deliveryAddress': deliveryAddress,
      if (driverId != null) 'driverId': driverId,
      'items': items,
    });
    return Order.fromJson(r.data);
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('/api/v1/orders/$id');
  }

  String _iso(DateTime d) => d.toIso8601String().split('T').first;
}

final orderApi = OrderApi();
