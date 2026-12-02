import '../api/api_client.dart';

class PurchaseApi {
  Future<List<dynamic>> list() async {
    final r = await ApiClient.dio.get('/api/v1/purchases');
    return r.data as List;
  }

  Future<Map<String, dynamic>> create({
    required int supplierId,
    DateTime? purchaseDate,
    required List<Map<String, dynamic>> items,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/purchases',
      data: {
        'supplierId': supplierId,
        if (purchaseDate != null)
          'purchaseDate': purchaseDate.toIso8601String().split('T').first,
        'items': items,
      },
    );
    return r.data as Map<String, dynamic>;
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('/api/v1/purchases/$id');
  }
}

final purchaseApi = PurchaseApi();
