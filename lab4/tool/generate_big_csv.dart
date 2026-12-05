import 'dart:io';
import 'dart:math';

import 'package:meter_readings/meter_readings.dart';
import 'package:path/path.dart' as p;

/// Кількість рядків за замовчуванням.
const defaultLines = 500000;

/// Генерує великий CSV-файл для перевірки потокового імпорту.
///
/// Використання: `dart run tool/generate_big_csv.dart [кількість] [шлях]`.
/// За замовчуванням пише `build/big_readings.csv` (каталог `build/`
/// ігнорується Git).
Future<void> main(List<String> args) async {
  final count = args.isNotEmpty ? int.parse(args[0]) : defaultLines;
  final path = args.length > 1 ? args[1] : p.join('build', 'big_readings.csv');
  await File(path).parent.create(recursive: true);
  final sink = File(path).openWrite();
  final random = Random(1);
  final start = DateTime(2020);
  var value = 0.0;
  for (var i = 1; i <= count; i++) {
    final previous = value;
    value += random.nextInt(400) + random.nextDouble();
    final date = start.add(Duration(days: i % 2000));
    sink.writeln(
      MeterReading(
        'B$i',
        DateTime(date.year, date.month, date.day),
        ServiceType.electricity,
        'EL-${(100000 + i % 900000).toString().padLeft(6, '0')}',
        double.parse(previous.toStringAsFixed(1)),
        double.parse(value.toStringAsFixed(1)),
        4.32,
      ).toCsv(),
    );
  }
  await sink.close();
  stdout.writeln('Записано $count рядків у $path');
}
