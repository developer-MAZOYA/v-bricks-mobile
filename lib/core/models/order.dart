enum OrderStatus { pending, inProduction, ready, delivered, paid, cancelled }

OrderStatus parseOrderStatus(String s) => switch (s.toUpperCase()) {
      'PENDING' => OrderStatus.pending,
      'IN_PRODUCTION' => OrderStatus.inProduction,
      'READY' => OrderStatus.ready,
      'DELIVERED' => OrderStatus.delivered,
      'PAID' => OrderStatus.paid,
      'CANCELLED' => OrderStatus.cancelled,
      _ => OrderStatus.pending,
    };

String orderStatusWire(OrderStatus s) => switch (s) {
      OrderStatus.pending => 'PENDING',
      OrderStatus.inProduction => 'IN_PRODUCTION',
      OrderStatus.ready => 'READY',
      OrderStatus.delivered => 'DELIVERED',
      OrderStatus.paid => 'PAID',
      OrderStatus.cancelled => 'CANCELLED',
    };

String orderStatusLabel(OrderStatus s) => switch (s) {
      OrderStatus.pending => 'Pending',
      OrderStatus.inProduction => 'In Production',
      OrderStatus.ready => 'Ready',
      OrderStatus.delivered => 'Delivered',
      OrderStatus.paid => 'Paid',
      OrderStatus.cancelled => 'Cancelled',
    };

class Order {
  final int id;
  final int customerId;
  final DateTime? orderDate;
  final DateTime? deliveryDate;
  final String? deliveryAddress;
  final OrderStatus status;
  final double totalAmount;
  final double amountPaid;
  final double balance;
  final int? driverId;

  Order({
    required this.id,
    required this.customerId,
    this.orderDate,
    this.deliveryDate,
    this.deliveryAddress,
    required this.status,
    required this.totalAmount,
    required this.amountPaid,
    required this.balance,
    this.driverId,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'],
        customerId: j['customerId'],
        orderDate: j['orderDate'] != null ? DateTime.tryParse(j['orderDate']) : null,
        deliveryDate: j['deliveryDate'] != null ? DateTime.tryParse(j['deliveryDate']) : null,
        deliveryAddress: j['deliveryAddress'],
        status: parseOrderStatus(j['status'] ?? 'PENDING'),
        totalAmount: (j['totalAmount'] ?? 0).toDouble(),
        amountPaid: (j['amountPaid'] ?? 0).toDouble(),
        balance: (j['balance'] ?? 0).toDouble(),
        driverId: j['driverId'],
      );
}

class OrderItem {
  final int id;
  final int orderId;
  final int productId;
  final double quantity;
  final double unitPrice;
  final double subtotal;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        id: j['id'],
        orderId: j['orderId'],
        productId: j['productId'],
        quantity: (j['quantity'] ?? 0).toDouble(),
        unitPrice: (j['unitPrice'] ?? 0).toDouble(),
        subtotal: (j['subtotal'] ?? 0).toDouble(),
      );
}
