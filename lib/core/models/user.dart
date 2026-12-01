class AuthUser {
  final int userId;
  final String email;
  final String fullName;
  final String role;

  AuthUser({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
  });

  factory AuthUser.fromTokenPayload(Map<String, dynamic> j) => AuthUser(
        userId: j['uid'],
        email: j['sub'],
        fullName: j['name'] ?? '',
        role: j['role'] ?? 'CUSTOMER',
      );
}
