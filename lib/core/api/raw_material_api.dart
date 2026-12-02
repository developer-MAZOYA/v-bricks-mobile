import '../api/api_client.dart';
import '../models/models.dart';

class RawMaterialApi {
  Future<List<RawMaterial>> list() async {
    final r = await ApiClient.dio.get('/api/v1/raw-materials');
    return (r.data as List).map((j) => RawMaterial.fromJson(j)).toList();
  }

  Future<List<RawMaterial>> lowStock() async {
    final r = await ApiClient.dio.get('/api/v1/raw-materials/low-stock');
    return (r.data as List).map((j) => RawMaterial.fromJson(j)).toList();
  }

  Future<List<StockMovement>> movements(int materialId) async {
    final r = await ApiClient.dio.get(
      '/api/v1/stock-movements/by-material/$materialId',
    );
    return (r.data as List).map((j) => StockMovement.fromJson(j)).toList();
  }

  Future<StockMovement> recordMovement({
    required int rawMaterialId,
    required String type, // 'IN' or 'OUT'
    required double quantity,
    String? reason,
    DateTime? movedOn,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/stock-movements',
      data: {
        'rawMaterialId': rawMaterialId,
        'type': type,
        'quantity': quantity,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
        if (movedOn != null)
          'movedOn': movedOn.toIso8601String().split('T').first,
      },
    );
    return StockMovement.fromJson(r.data);
  }
}

final rawMaterialApi = RawMaterialApi();
