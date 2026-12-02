import '../api/api_client.dart';

/// Generic CRUD helper reused by all master-data services.
class CrudApi {
  final String path;
  const CrudApi(this.path);

  Future<List<dynamic>> list() async {
    final r = await ApiClient.dio.get(path);
    return r.data as List;
  }

  Future<Map<String, dynamic>> get(int id) async {
    final r = await ApiClient.dio.get('$path/$id');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final r = await ApiClient.dio.post(path, data: body);
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> update(int id, Map<String, dynamic> body) async {
    final r = await ApiClient.dio.put('$path/$id', data: body);
    return r.data as Map<String, dynamic>;
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('$path/$id');
  }
}
