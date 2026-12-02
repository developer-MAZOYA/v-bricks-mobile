import '../api/api_client.dart';

class ExpenseApi {
  Future<List<dynamic>> list() async {
    final r = await ApiClient.dio.get('/api/v1/expenditures');
    return r.data as List;
  }

  Future<Map<String, dynamic>> record({
    required int categoryId,
    required double amount,
    String? description,
    DateTime? expenseDate,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/expenditures',
      data: {
        'categoryId': categoryId,
        'amount': amount,
        if (description != null && description.isNotEmpty)
          'description': description,
        if (expenseDate != null)
          'expenseDate': expenseDate.toIso8601String().split('T').first,
      },
    );
    return r.data as Map<String, dynamic>;
  }

  Future<void> delete(int id) async {
    await ApiClient.dio.delete('/api/v1/expenditures/$id');
  }
}

final expenseApi = ExpenseApi();
