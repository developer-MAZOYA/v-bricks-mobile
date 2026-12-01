import '../api/api_client.dart';
import '../models/models.dart';

class PurchaseApi {
  Future<List<Purchase>> list() async {
    final response = await ApiClient.dio.get('/api/v1/purchases');
    return (response.data as List)
        .map((json) => Purchase.fromJson(json))
        .toList();
  }

  Future<Purchase> get(int id) async {
    final response = await ApiClient.dio.get('/api/v1/purchases/$id');
    return Purchase.fromJson(response.data);
  }

  Future<List<PurchaseItem>> items(int purchaseId) async {
    final response = await ApiClient.dio.get(
      '/api/v1/purchase-items/by-purchase/$purchaseId',
    );
    return (response.data as List)
        .map((json) => PurchaseItem.fromJson(json))
        .toList();
  }

  Future<Purchase> create({
    required int supplierId,
    DateTime? purchaseDate,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await ApiClient.dio.post(
      '/api/v1/purchases',
      data: {
        'supplierId': supplierId,
        if (purchaseDate != null)
          'purchaseDate': purchaseDate.toIso8601String().split('T').first,
        'items': items,
      },
    );

    return Purchase.fromJson(response.data);
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('/api/v1/purchases/$id');
  }
}

final purchaseApi = PurchaseApi();
