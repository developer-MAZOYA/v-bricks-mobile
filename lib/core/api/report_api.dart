import '../api/api_client.dart';

class ReportApi {
  Future<Map<String, dynamic>> sales(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/sales?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> receivables() async {
    final r = await ApiClient.dio.get('/api/v1/reports/receivables');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> stock() async {
    final r = await ApiClient.dio.get('/api/v1/reports/stock');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> production(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/production?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> expenses(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/expenses?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> pnl(String from, String to) async {
    final r = await ApiClient.dio.get('/api/v1/reports/pnl?from=$from&to=$to');
    return r.data as Map<String, dynamic>;
  }
}

final reportApi = ReportApi();
