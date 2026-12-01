import '../api/api_client.dart';
import '../models/models.dart';

class DashboardApi {
  Future<List<Order>> orders() async {
    final r = await ApiClient.dio.get('/api/v1/orders');
    return (r.data as List).map((j) => Order.fromJson(j)).toList();
  }

  Future<List<Order>> unpaidOrders() async {
    final r = await ApiClient.dio.get('/api/v1/orders/unpaid');
    return (r.data as List).map((j) => Order.fromJson(j)).toList();
  }

  Future<List<Customer>> customers() async {
    final r = await ApiClient.dio.get('/api/v1/customers');
    return (r.data as List).map((j) => Customer.fromJson(j)).toList();
  }

  Future<List<RawMaterial>> rawMaterials() async {
    final r = await ApiClient.dio.get('/api/v1/raw-materials');
    return (r.data as List).map((j) => RawMaterial.fromJson(j)).toList();
  }

  Future<List<dynamic>> lowStock() async {
    final r = await ApiClient.dio.get('/api/v1/raw-materials/low-stock');
    return (r.data as List).map((j) => RawMaterial.fromJson(j)).toList();
  }

  Future<List<dynamic>> expenditures() async {
    final r = await ApiClient.dio.get('/api/v1/expenditures');
    return r.data as List;
  }

  Future<List<dynamic>> products() async {
    final r = await ApiClient.dio.get('/api/v1/products');
    return r.data as List;
  }

  Future<List<dynamic>> productionBatches() async {
    final r = await ApiClient.dio.get('/api/v1/production-batches');
    return r.data as List;
  }
}

final dashboardApi = DashboardApi();
