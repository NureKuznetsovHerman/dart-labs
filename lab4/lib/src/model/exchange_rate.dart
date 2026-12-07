/// Офіційний курс валюти НБУ.
library;

/// Шаблон дати НБУ `ДД.ММ.РРРР`.
final _nbuDatePattern = RegExp(
  r'^(?<day>\d{2})\.(?<month>\d{2})\.(?<year>\d{4})$',
);

/// Курс однієї валюти до гривні на дату [date].
class const ExchangeRate(
  /// Літерний код валюти ISO 4217 (`USD`, `EUR`).
  final String code,

  /// Назва валюти українською.
  final String name,

  /// Скільки гривень коштує одиниця валюти.
  final double rate,

  /// Дата, на яку встановлено курс.
  final DateTime date,
) {
  /// Створює курс із наперед відомих значень.
  this;

  /// Створює курс з елемента відповіді API НБУ.
  ///
  /// Очікуваний формат: `{"r030":840,"txt":"Долар США","rate":41.5,
  /// "cc":"USD","exchangedate":"07.12.2026"}`. Поля приводяться до типів
  /// явно; невідповідність типів дає [TypeError], некоректна дата —
  /// [FormatException].
  factory ExchangeRate.fromJson(Map<String, Object?> json) {
    final dateText = json['exchangedate'] as String;
    final match = _nbuDatePattern.firstMatch(dateText);
    if (match == null) throw FormatException('некоректна дата', dateText);
    int group(String name) => int.parse(match.namedGroup(name) ?? '');
    return ExchangeRate(
      json['cc'] as String,
      json['txt'] as String,
      (json['rate'] as num).toDouble(),
      DateTime(group('year'), group('month'), group('day')),
    );
  }

  /// Перераховує суму [uah] у гривнях у цю валюту.
  double fromUah(double uah) => uah / rate;

  @override
  String toString() => '$code ($name): ${rate.toStringAsFixed(4)} грн';
}
