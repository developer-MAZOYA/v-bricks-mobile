class Payment {
  final int id;
  final int orderId;
  final double amount;
  final DateTime? paidOn;
  final String? method;

  Payment({
    required this.id,
    required this.orderId,
    required this.amount,
    this.paidOn,
    this.method,
  });

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'],
        orderId: j['orderId'],
        amount: (j['amount'] ?? 0).toDouble(),
        paidOn: j['paidOn'] != null ? DateTime.tryParse(j['paidOn']) : null,
        method: j['method'],
      );
}
