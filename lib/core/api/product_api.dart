import '../api/api_client.dart';

class ProductApi {
  Future<List<dynamic>> list() async {
    final r = await ApiClient.dio.get('/api/v1/products');
    return r.data as List;
  }
}

final productApi = ProductApi();
