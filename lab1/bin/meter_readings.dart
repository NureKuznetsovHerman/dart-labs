import 'package:meter_readings/data.dart';
import 'package:meter_readings/parsing.dart';

/// Точка входу: розбирає вхідні дані й виводить помилки розбору.
void main() {
  final (:readings, :errors) = parseAll(rawReadings);
  print('Вхідних рядків: ${rawReadings.length}');
  print('Розібрано: ${readings.length}, помилок розбору: ${errors.length}');
  errors.forEach(print);
}
