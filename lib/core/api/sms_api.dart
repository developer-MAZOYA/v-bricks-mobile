import '../api/api_client.dart';

class SmsApi {
  Future<List<dynamic>> logs() async {
    final r = await ApiClient.dio.get('/api/v1/sms/logs');
    return r.data as List;
  }

  Future<void> test(String phone, String message) async {
    await ApiClient.dio.post('/api/v1/sms/test', data: {
      'phone': phone,
      'message': message,
    });
  }
}

final smsApi = SmsApi();
