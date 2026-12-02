import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../utils/formatters.dart';

class ShareService {
  static Future<void> shareOrderReceipt({
    required Order order,
    required String customerName,
    required List<OrderItem> items,
    required Map<int, String> productNames,
  }) async {
    final buffer = StringBuffer()
      ..writeln('VibratedBricks Industry')
      ..writeln('Order #${order.id}')
      ..writeln('Customer: $customerName')
      ..writeln('Date: ${dateFmt(order.orderDate)}')
      ..writeln('')
      ..writeln('Items:');
    for (final i in items) {
      buffer.writeln(
        '  • ${productNames[i.productId] ?? '#${i.productId}'} — ${i.quantity} × ${tzs(i.unitPrice)} = ${tzs(i.subtotal)}',
      );
    }
    buffer
      ..writeln('')
      ..writeln('Total: ${tzs(order.totalAmount)}')
      ..writeln('Paid:  ${tzs(order.amountPaid)}')
      ..writeln('Balance: ${tzs(order.balance)}')
      ..writeln('')
      ..writeln('Status: ${orderStatusLabel(order.status)}')
      ..writeln('')
      ..writeln('Thank you for your business!');

    await SharePlus.instance.share(
      ShareParams(text: buffer.toString(), subject: 'Order #${order.id}'),
    );
  }
}
