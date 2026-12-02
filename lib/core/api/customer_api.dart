import '../api/api_client.dart';
import '../models/models.dart';

class CustomerApi {
  Future<List<Customer>> list() async {
    final r = await ApiClient.dio.get('/api/v1/customers');
    return (r.data as List).map((j) => Customer.fromJson(j)).toList();
  }

  Future<Customer> create({
    required String name,
    String? phone,
    String? location,
    String? email,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/customers',
      data: {
        'name': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (location != null && location.isNotEmpty) 'location': location,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );
    return Customer.fromJson(r.data);
  }

  Future<Customer> update(
    int id, {
    required String name,
    String? phone,
    String? location,
    String? email,
  }) async {
    final r = await ApiClient.dio.put(
      '/api/v1/customers/$id',
      data: {
        'name': name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (location != null && location.isNotEmpty) 'location': location,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );
    return Customer.fromJson(r.data);
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('/api/v1/customers/$id');
  }
}

final customerApi = CustomerApi();
