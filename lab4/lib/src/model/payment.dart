/// Оплата за комунальну послугу.
library;

import 'dated.dart';
import 'identifiable.dart';
import 'service_type.dart';

/// Платіж за послугу [service] на суму [amount] грн, здійснений [paidAt].
class const Payment(
  super.id,

  /// Послуга, за яку сплачено.
  final ServiceType service,

  /// Сума платежу, грн.
  final double amount,

  /// Дата платежу.
  final DateTime paidAt,
) extends Entity with Dated {
  /// Створює платіж.
  this;

  @override
  DateTime get recordedAt => paidAt;

  @override
  String toString() =>
      'Payment($stamp, ${service.label}, ${amount.toStringAsFixed(2)} грн)';
}
