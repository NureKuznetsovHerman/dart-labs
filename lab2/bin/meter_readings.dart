import 'package:meter_readings/data.dart';
import 'package:meter_readings/meter.dart';
import 'package:meter_readings/meter_reading.dart';

/// Точка входу: розбір показань у об'єкти.
void main() {
  final results = rawReadings.map(MeterReading.tryParse).toList();
  final readings = results.map((r) => r.reading).nonNulls.toList();
  for (final (index, r) in results.indexed) {
    if (r.error case final error?) print('рядок ${index + 1}: $error');
  }
  readings.take(3).forEach(print);

  try {
    MeterReading.fromCsv(rawReadings[14]);
  } on FormatException catch (e) {
    print('fromCsv: ${e.message}');
  }

  final a = Meter('EL-104233', readings.first.service);
  final b = Meter('EL-104233', readings.first.service);
  print(
    'Той самий лічильник: ${identical(a, b)}, у кеші: ${Meter.cachedCount}',
  );

  final first = MeterReading.fromCsv(rawReadings.first);
  final twin = MeterReading.fromCsv(rawReadings.first);
  final set = {first, twin};
  print(
    'Однакові показання: == ${first == twin}, '
    'identical ${identical(first, twin)}, розмір Set: ${set.length}',
  );
}
