import 'package:meter_readings/data.dart';
import 'package:meter_readings/parsing.dart';
import 'package:meter_readings/pipelines.dart';
import 'package:meter_readings/validation.dart';

/// Точка входу: розбір, валідація та агрегація показань.
void main() {
  final (:readings, :errors) = parseAll(rawReadings);
  print('Вхідних рядків: ${rawReadings.length}');
  print('Розібрано: ${readings.length}, помилок розбору: ${errors.length}');
  errors.forEach(print);

  final invalid = readings.where((r) => !isValid(r));
  for (final r in invalid) {
    print('${r.id}: ${validate(r).join('; ')}');
  }
  final valid = readings.where(isValid).toList();
  print('Коректних показань: ${valid.length}');

  print('\nЕлектроенергія по місяцях:');
  toConsumptionLines(byService(valid, 'electricity')).forEach(print);

  final stats = costStats(valid);
  print(
    '\nВартість: усього ${stats.total.toStringAsFixed(2)} грн, '
    'середня ${stats.average.toStringAsFixed(2)}, '
    'мін ${stats.min.toStringAsFixed(2)}, '
    'макс ${stats.max.toStringAsFixed(2)}',
  );
}
