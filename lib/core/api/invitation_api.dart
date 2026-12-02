import '../api/api_client.dart';
import '../models/invitation.dart';

class InvitationApi {
  Future<List<Invitation>> list() async {
    final r = await ApiClient.dio.get('/api/v1/invitations');
    return (r.data as List).map((j) => Invitation.fromJson(j)).toList();
  }

  Future<Invitation> create({
    required String email,
    required String fullName,
    required String role,
  }) async {
    final r = await ApiClient.dio.post(
      '/api/v1/invitations',
      data: {'email': email, 'fullName': fullName, 'role': role},
    );
    return Invitation.fromJson(r.data);
  }

  Future<void> revoke(int id) async {
    await ApiClient.dio.delete('/api/v1/invitations/$id');
  }
}

final invitationApi = InvitationApi();
