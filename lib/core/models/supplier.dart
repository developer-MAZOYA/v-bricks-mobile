class Supplier {
  final int id;
  final String name;
  final String? phone;
  final String? location;
  final String? email;

  Supplier({
    required this.id,
    required this.name,
    this.phone,
    this.location,
    this.email,
  });

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
    id: (json['id'] as num).toInt(),
    name: json['name']?.toString() ?? '',
    phone: json['phone']?.toString(),
    location: json['location']?.toString(),
    email: json['email']?.toString(),
  );
}
