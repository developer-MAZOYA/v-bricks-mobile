class Invitation {
  final int id;
  final String email;
  final String fullName;
  final String role;
  final DateTime expiresAt;
  final DateTime createdAt;
  final bool expired;

  Invitation({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.expiresAt,
    required this.createdAt,
    required this.expired,
  });

  factory Invitation.fromJson(Map<String, dynamic> j) => Invitation(
    id: j['id'],
    email: j['email'] ?? '',
    fullName: j['fullName'] ?? '',
    role: j['role'] ?? '',
    expiresAt: DateTime.tryParse(j['expiresAt'] ?? '') ?? DateTime.now(),
    createdAt: DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
    expired: j['expired'] ?? false,
  );
}
