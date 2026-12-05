/// Клас-сутність «показання лічильника».
library;

import 'dated.dart';
import 'extensions.dart';
import 'identifiable.dart';
import 'meter.dart';
import 'service_type.dart';

/// Роздільник полів у CSV-рядку показання.
const fieldSeparator = ';';

/// Кількість полів, яку має містити коректний CSV-рядок.
const expectedFieldCount = 7;

/// Поля, розібрані з CSV-рядка, до створення об'єкта.
typedef CsvFields = ({
  String id,
  DateTime date,
  ServiceType service,
  String meterNo,
  double previous,
  double current,
  double tariff,
});

/// Незмінне показання лічильника.
///
/// Оголошено первинним конструктором (Dart 3.13): параметри `final`
/// у заголовку класу одночасно оголошують поля й ініціалізують їх.
class const MeterReading(
  super.id,

  /// Дата зняття показання.
  final DateTime date,

  /// Тип послуги.
  final ServiceType service,

  /// Заводський номер лічильника.
  final String meterNo,

  /// Попереднє значення лічильника.
  final double previous,

  /// Поточне значення лічильника.
  final double current,

  /// Тариф, грн за одиницю.
  final double tariff,
) extends Entity with Dated {
  /// Створює показання з уже перевіреними значеннями.
  this;

  /// Розбирає CSV-рядок [line].
  ///
  /// Кидає [FormatException], якщо рядок пошкоджений. Для пакетного розбору
  /// без винятків використовуйте [tryParse].
  MeterReading.fromCsv(String line) : this._fromFields(_fieldsOrThrow(line));

  MeterReading._fromFields(CsvFields f)
    : this(f.id, f.date, f.service, f.meterNo, f.previous, f.current, f.tariff);

  /// Створює показання з JSON-об'єкта [json] (результату `jsonDecode`).
  ///
  /// Кожне поле приводиться до очікуваного типу явно (`as String`,
  /// `as num`). Якщо поля немає або тип не той, виникає [TypeError];
  /// невідома послуга чи некоректна дата дають [FormatException].
  factory MeterReading.fromJson(Map<String, Object?> json) {
    final code = json['service'] as String;
    final dateText = json['date'] as String;
    return MeterReading(
      json['id'] as String,
      parseStrictDate(dateText) ??
          (throw FormatException('некоректна дата', dateText)),
      ServiceType.fromCode(code) ??
          (throw FormatException('невідома послуга', code)),
      json['meterNo'] as String,
      (json['previous'] as num).toDouble(),
      (json['current'] as num).toDouble(),
      (json['tariff'] as num).toDouble(),
    );
  }

  /// Перетворює показання на JSON-сумісну мапу.
  Map<String, Object?> toJson() => {
    'id': id,
    'date': date.isoDate,
    'service': service.code,
    'meterNo': meterNo,
    'previous': previous,
    'current': current,
    'tariff': tariff,
  };

  /// Перетворює показання на CSV-рядок у форматі [MeterReading.fromCsv].
  String toCsv() => [
    id,
    date.isoDate,
    service.code,
    meterNo,
    previous,
    current,
    tariff,
  ].join(fieldSeparator);

  @override
  DateTime get recordedAt => date;

  /// Лічильник, з якого знято показання (спільний об'єкт для всіх показань
  /// одного лічильника).
  Meter get meter => Meter(meterNo, service);

  /// Обсяг спожитого ресурсу.
  double get consumption => current - previous;

  /// Вартість спожитого ресурсу, грн.
  double get cost => consumption * tariff;

  /// Розбирає [line] без винятків: повертає показання або опис помилки.
  static ({MeterReading? reading, String? error}) tryParse(String line) =>
      switch (parseFields(line)) {
        (fields: final CsvFields f, error: _) => (
          reading: MeterReading._fromFields(f),
          error: null,
        ),
        (fields: null, :final error) => (reading: null, error: error),
      };

  static CsvFields _fieldsOrThrow(String line) => switch (parseFields(line)) {
    (fields: final CsvFields f, error: _) => f,
    (fields: null, :final error) => throw FormatException(
      error ?? 'невідома помилка',
      line,
    ),
  };

  /// Перевіряє діапазони значень і повертає перелік порушень.
  List<String> validate({DateTime? now}) {
    final today = now ?? DateTime.now();
    return [
      if (date.isAfter(today)) 'дата показання в майбутньому',
      if (!meter.hasValidSerial)
        'номер лічильника «$meterNo» не відповідає формату XX-000000',
      if (previous < 0) 'попереднє значення від’ємне',
      if (current < previous)
        'поточне значення $current менше за попереднє $previous',
      if (!service.acceptsTariff(tariff))
        'тариф $tariff поза діапазоном (0; ${service.maxTariff}]',
    ];
  }

  /// Порівняння за значенням: однакові всі поля.
  @override
  bool operator ==(Object other) =>
      other is MeterReading &&
      other.id == id &&
      other.date == date &&
      other.service == service &&
      other.meterNo == meterNo &&
      other.previous == previous &&
      other.current == current &&
      other.tariff == tariff;

  @override
  int get hashCode =>
      Object.hash(id, date, service, meterNo, previous, current, tariff);

  @override
  String toString() =>
      'MeterReading($id, ${date.isoDate}, '
      '${service.label}, ${service.format(consumption)}, '
      '${cost.toStringAsFixed(2)} грн)';
}

/// Шаблон дати `РРРР-ММ-ДД` з іменованими групами.
final _datePattern = RegExp(r'^(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})$');

/// Суворо розбирає дату [text]; повертає `null` для неіснуючої дати.
DateTime? parseStrictDate(String text) {
  final match = _datePattern.firstMatch(text);
  if (match == null) return null;
  final [year, month, day] = [
    'year',
    'month',
    'day',
  ].map((g) => int.parse(match.namedGroup(g)!)).toList();
  final date = DateTime(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}

/// Розбирає CSV-рядок [line] у набір полів без створення об'єкта.
({CsvFields? fields, String? error}) parseFields(String line) {
  final parts = line.split(fieldSeparator).map((f) => f.trim()).toList();
  if (parts.length != expectedFieldCount) {
    return (
      fields: null,
      error: 'очікувалося $expectedFieldCount полів, отримано ${parts.length}',
    );
  }
  final [id, dateText, code, meterNo, prevText, currText, tariffText] = parts;
  final date = parseStrictDate(dateText);
  final service = ServiceType.fromCode(code);
  final previous = double.tryParse(prevText);
  final current = double.tryParse(currText);
  final tariff = double.tryParse(tariffText);
  return switch ((date, service, previous, current, tariff)) {
    (null, _, _, _, _) => (fields: null, error: 'некоректна дата «$dateText»'),
    (_, null, _, _, _) => (fields: null, error: 'невідома послуга «$code»'),
    (
      final DateTime d,
      final ServiceType s,
      final double p,
      final double c,
      final double t,
    ) =>
      (
        fields: (
          id: id,
          date: d,
          service: s,
          meterNo: meterNo,
          previous: p,
          current: c,
          tariff: t,
        ),
        error: null,
      ),
    _ => (fields: null, error: 'нечислове значення в числовому полі'),
  };
}
