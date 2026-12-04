import 'package:meter_readings/meter_readings.dart';

/// Точка входу (тимчасово): звіт за вбудованими даними.
void main() {
  final (readings, _) = parseAll(rawReadings);
  print(buildReport(readings.where((r) => r.validate().isEmpty).toList()));
}
