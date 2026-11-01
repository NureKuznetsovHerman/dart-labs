/// Розбір рядків вхідних даних у записи [Reading].
library;

import 'data.dart';
import 'reading.dart';

/// Шаблон дати `РРРР-ММ-ДД` з іменованими групами.
final datePattern = RegExp(r'^(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})$');

/// Суворо розбирає дату [text] у форматі `РРРР-ММ-ДД`.
///
/// На відміну від [DateTime.tryParse], який «нормалізує» `2026-13-45`
/// у 14 лютого 2027 року, ця функція повертає `null` для неіснуючої дати.
DateTime? parseStrictDate(String text) {
  final match = datePattern.firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match.namedGroup('year')!);
  final month = int.parse(match.namedGroup('month')!);
  final day = int.parse(match.namedGroup('day')!);
  final date = DateTime(year, month, day);
  final sameDate = date.year == year && date.month == month && date.day == day;
  return sameDate ? date : null;
}

/// Розбирає рядок [line] у показання лічильника.
///
/// Ніколи не кидає винятків: для пошкодженого рядка повертає запис,
/// у якому `reading == null`, а `error` пояснює причину.
ParseResult parseLine(String line) {
  final fields = line.split(fieldSeparator).map((f) => f.trim()).toList();
  if (fields.length != expectedFieldCount) {
    return (
      reading: null,
      error: 'очікувалося $expectedFieldCount полів, отримано ${fields.length}',
    );
  }
  final [id, dateText, service, meterNo, prevText, currText, tariffText] =
      fields;

  final date = parseStrictDate(dateText);
  if (date == null) {
    return (reading: null, error: 'некоректна дата «$dateText»');
  }
  final previous = double.tryParse(prevText);
  final current = double.tryParse(currText);
  final tariff = double.tryParse(tariffText);
  if (previous == null || current == null || tariff == null) {
    return (reading: null, error: 'нечислове значення в числовому полі');
  }
  return (
    reading: (
      id: id,
      date: date,
      service: service,
      meterNo: meterNo,
      previous: previous,
      current: current,
      tariff: tariff,
    ),
    error: null,
  );
}

/// Розбирає всі рядки [lines], розділяючи успішні записи й помилки.
///
/// Повертає запис із двох списків: розібрані показання та повідомлення
/// про помилки у форматі `рядок N: причина`.
({List<Reading> readings, List<String> errors}) parseAll(
  Iterable<String> lines,
) {
  final results = lines.map(parseLine).toList();
  final readings = results.map((r) => r.reading).nonNulls.toList();
  final errors = results.indexed
      .where((entry) => entry.$2.error != null)
      .map((entry) => 'рядок ${entry.$1 + 1}: ${entry.$2.error}')
      .toList();
  return (readings: readings, errors: errors);
}
