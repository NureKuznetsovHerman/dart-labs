/// Лічильник як фізичний пристрій.
library;

import 'identifiable.dart';
import 'service_type.dart';

/// Лічильник комунальної послуги; ідентифікатор — заводський номер.
///
/// Для одного заводського номера в програмі існує рівно один об'єкт:
/// фабричний конструктор повертає вже створений екземпляр із кешу.
class Meter extends Entity {
  Meter._(super.id, this.service);

  /// Повертає лічильник із заводським номером [serialNo].
  ///
  /// Якщо такий лічильник уже створювався, повертає той самий об'єкт,
  /// інакше створює новий і кладе його в кеш.
  factory Meter(String serialNo, ServiceType service) =>
      _cache.putIfAbsent(serialNo, () => Meter._(serialNo, service));

  static final Map<String, Meter> _cache = {};

  /// Шаблон заводського номера: дві літери, дефіс, шість цифр.
  static final serialPattern = RegExp(
    r'^(?<prefix>[A-Z]{2})-(?<serial>\d{6})$',
  );

  /// Кількість лічильників у кеші.
  static int get cachedCount => _cache.length;

  /// Послуга, яку обліковує лічильник.
  final ServiceType service;

  /// Чи відповідає заводський номер формату `XX-000000`.
  bool get hasValidSerial => serialPattern.hasMatch(id);

  @override
  String toString() => 'Meter($id, ${service.label})';
}
