import 'package:intl/intl.dart';

final _tzs = NumberFormat.currency(
  locale: 'en_TZ',
  symbol: 'TZS ',
  decimalDigits: 0,
);
final _date = DateFormat('dd MMM yyyy', 'en_GB');
final _dateShort = DateFormat('dd MMM', 'en_GB');

String tzs(num? v) {
  if (v == null) return 'TZS 0';
  return _tzs.format(v);
}

String dateFmt(DateTime? d) => d == null ? '—' : _date.format(d);
String dateShort(DateTime? d) => d == null ? '—' : _dateShort.format(d);
String monthLabel(int month) =>
    DateFormat('MMM').format(DateTime(2000, month, 1));
