class Customer {
  final int id;
  final String name;
  final String? phone;
  final String? location;
  final String? email;
  final int? userId;
  final DateTime? createdAt;

  Customer({
    required this.id,
    required this.name,
    this.phone,
    this.location,
    this.email,
    this.userId,
    this.createdAt,
  });

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
        id: j['id'],
        name: j['name'] ?? '',
        phone: j['phone'],
        location: j['location'],
        email: j['email'],
        userId: j['userId'],
        createdAt: j['createdAt'] != null ? DateTime.tryParse(j['createdAt']) : null,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'location': location,
        'email': email,
        if (userId != null) 'userId': userId,
      };
}
