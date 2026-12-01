import '../api/api_client.dart';
import '../models/models.dart';

class SupplierApi {
  Future<List<Supplier>> list() async {
    final response = await ApiClient.dio.get('/api/v1/suppliers');
    return (response.data as List)
        .map((json) => Supplier.fromJson(json))
        .toList();
  }
}

final supplierApi = SupplierApi();
