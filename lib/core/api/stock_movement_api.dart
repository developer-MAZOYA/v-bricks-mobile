import '../api/api_client.dart';
import '../models/models.dart';

class StockMovementApi {
  Future<List<StockMovement>> byMaterial(int rawMaterialId) async {
    final r = await ApiClient.dio.get(
      '/api/v1/stock-movements/by-material/$rawMaterialId',
    );
    return (r.data as List).map((j) => StockMovement.fromJson(j)).toList();
  }

  Future<List<StockMovement>> byDate(DateTime date) async {
    final iso = date.toIso8601String().split('T').first;
    final r = await ApiClient.dio.get(
      '/api/v1/stock-movements/by-date?date=$iso',
    );
    return (r.data as List).map((j) => StockMovement.fromJson(j)).toList();
  }
}

final stockMovementApi = StockMovementApi();
