import '../api/api_client.dart';

class UserAdminApi {
  Future<List<dynamic>> list() async {
    final r = await ApiClient.dio.get('/api/v1/users');
    return r.data as List;
  }

  Future<Map<String, dynamic>> create({
    required String fullName,
    required String email,
    required String password,
    required String role,
    bool active = true,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/users/admin',
      data: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'role': role,
        'active': active,
      },
    );
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> update(
    int id, {
    String? fullName,
    String? email,
    String? password,
    String? role,
    bool? active,
  }) async {
    final r = await ApiClient.dio.put(
      '/api/v1/users/admin/$id',
      data: {
        if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
        if (email != null && email.isNotEmpty) 'email': email,
        if (password != null && password.isNotEmpty) 'password': password,
        if (role != null) 'role': role,
        if (active != null) 'active': active,
      },
    );
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> toggleStatus(int id) async {
    final r = await ApiClient.dio.patch(
      '/api/v1/users/admin/$id/toggle-status',
    );
    return r.data as Map<String, dynamic>;
  }
}

final userAdminApi = UserAdminApi();
