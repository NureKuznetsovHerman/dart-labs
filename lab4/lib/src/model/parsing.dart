/// Пакетний розбір вхідних рядків у об'єкти [MeterReading].
library;

import 'meter_reading.dart';

/// Розбирає [lines] і повертає позиційний запис: показання та помилки.
(List<MeterReading>, List<String>) parseAll(Iterable<String> lines) {
  final results = lines.map(MeterReading.tryParse).toList();
  final readings = results.map((r) => r.reading).nonNulls.toList();
  final errors = [
    for (final (index, (reading: _, :error)) in results.indexed)
      if (error != null) 'рядок ${index + 1}: $error',
  ];
  return (readings, errors);
}
