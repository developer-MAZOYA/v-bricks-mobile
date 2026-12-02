import '../api/api_client.dart';
import '../models/models.dart';

class PaymentApi {
  Future<List<Payment>> byOrder(int orderId) async {
    final r = await ApiClient.dio.get('/api/v1/payments/by-order/$orderId');
    return (r.data as List).map((j) => Payment.fromJson(j)).toList();
  }

  Future<Payment> record({
    required int orderId,
    required double amount,
    String? method,
    DateTime? paidOn,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/payments',
      data: {
        'orderId': orderId,
        'amount': amount,
        if (method != null) 'method': method,
        if (paidOn != null) 'paidOn': paidOn.toIso8601String().split('T').first,
      },
    );
    return Payment.fromJson(r.data);
  }
}

final paymentApi = PaymentApi();
