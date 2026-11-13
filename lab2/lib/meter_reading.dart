/// Клас-сутність «показання лічильника».
library;

import 'data.dart';
import 'identifiable.dart';
import 'service_type.dart';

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
class MeterReading extends Entity {
  /// Створює показання з уже перевіреними значеннями.
  const MeterReading(
    super.id,
    this.date,
    this.service,
    this.meterNo,
    this.previous,
    this.current,
    this.tariff,
  );

  /// Розбирає CSV-рядок [line].
  ///
  /// Кидає [FormatException], якщо рядок пошкоджений. Для пакетного розбору
  /// без винятків використовуйте [tryParse].
  MeterReading.fromCsv(String line) : this._fromFields(_fieldsOrThrow(line));

  MeterReading._fromFields(CsvFields f)
    : this(f.id, f.date, f.service, f.meterNo, f.previous, f.current, f.tariff);

  /// Дата зняття показання.
  final DateTime date;

  /// Тип послуги.
  final ServiceType service;

  /// Заводський номер лічильника.
  final String meterNo;

  /// Попереднє значення лічильника.
  final double previous;

  /// Поточне значення лічильника.
  final double current;

  /// Тариф, грн за одиницю.
  final double tariff;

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
      if (!_meterNoPattern.hasMatch(meterNo))
        'номер лічильника «$meterNo» не відповідає формату XX-000000',
      if (previous < 0) 'попереднє значення від’ємне',
      if (current < previous)
        'поточне значення $current менше за попереднє $previous',
      if (!service.acceptsTariff(tariff))
        'тариф $tariff поза діапазоном (0; ${service.maxTariff}]',
    ];
  }

  static final _meterNoPattern = RegExp(r'^[A-Z]{2}-\d{6}$');

  @override
  String toString() =>
      'MeterReading($id, ${date.toIso8601String().substring(0, 10)}, '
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
