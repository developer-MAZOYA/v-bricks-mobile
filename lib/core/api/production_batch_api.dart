import '../api/api_client.dart';

class ProductionBatchApi {
  Future<List<dynamic>> list() async {
    final r = await ApiClient.dio.get('/api/v1/production-batches');
    return r.data as List;
  }

  Future<Map<String, dynamic>> create({
    required int productId,
    required double quantityProduced,
    double wastageQty = 0,
    String? wastageReason,
    double? productionCost,
    DateTime? producedOn,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/production-batches',
      data: {
        'productId': productId,
        'quantityProduced': quantityProduced,
        if (wastageQty > 0) 'wastageQty': wastageQty,
        if (wastageReason != null && wastageReason.isNotEmpty)
          'wastageReason': wastageReason,
        if (productionCost != null) 'productionCost': productionCost,
        if (producedOn != null)
          'producedOn': producedOn.toIso8601String().split('T').first,
      },
    );
    return r.data as Map<String, dynamic>;
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('/api/v1/production-batches/$id');
  }
}

final productionBatchApi = ProductionBatchApi();
