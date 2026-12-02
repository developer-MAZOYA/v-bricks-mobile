import '../api/api_client.dart';

class SalaryApi {
  Future<List<dynamic>> assignmentsByEmployee(int employeeId) async {
    final r = await ApiClient.dio.get(
      '/api/v1/employee-salaries/by-employee/$employeeId',
    );
    return r.data as List;
  }

  Future<Map<String, dynamic>> assign({
    required int employeeId,
    required int salaryTypeId,
    required double amount,
    DateTime? effectiveFrom,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/employee-salaries',
      data: {
        'employeeId': employeeId,
        'salaryTypeId': salaryTypeId,
        'amount': amount,
        if (effectiveFrom != null)
          'effectiveFrom': effectiveFrom.toIso8601String().split('T').first,
      },
    );
    return r.data as Map<String, dynamic>;
  }

  Future<void> deleteAssignment(int id) async {
    await ApiClient.dio.delete('/api/v1/employee-salaries/$id');
  }

  Future<List<dynamic>> paymentsByEmployee(int employeeId) async {
    final r = await ApiClient.dio.get(
      '/api/v1/salary-payments/by-employee/$employeeId',
    );
    return r.data as List;
  }

  Future<Map<String, dynamic>> recordPayment({
    required int employeeId,
    String? period,
    required double amount,
    DateTime? paidOn,
    String? note,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/salary-payments',
      data: {
        'employeeId': employeeId,
        if (period != null && period.isNotEmpty) 'period': period,
        'amount': amount,
        if (paidOn != null) 'paidOn': paidOn.toIso8601String().split('T').first,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
    return r.data as Map<String, dynamic>;
  }
}

final salaryApi = SalaryApi();
