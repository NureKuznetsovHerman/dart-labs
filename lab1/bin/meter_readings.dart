import 'package:meter_readings/closures.dart';
import 'package:meter_readings/data.dart';
import 'package:meter_readings/formatting.dart';
import 'package:meter_readings/grouping.dart';
import 'package:meter_readings/parsing.dart';
import 'package:meter_readings/pipelines.dart';
import 'package:meter_readings/reading.dart';
import 'package:meter_readings/report.dart';
import 'package:meter_readings/validation.dart';

/// Поріг «дорогого» показання для демонстрації фабрики предикатів, грн.
const expensiveThreshold = 1000.0;

/// Точка входу: розбір, валідація, агрегація та звіт за показаннями.
void main() {
  final processed = makeCounter();
  final (:readings, :errors) = parseAll(rawReadings);
  print('Вхідних рядків: ${rawReadings.length}');
  print('Розібрано: ${readings.length}, помилок розбору: ${errors.length}');
  errors.forEach(print);

  final valid = <Reading>[];
  var processedCount = 0;
  for (final r in readings) {
    processedCount = processed();
    final problems = validate(r);
    if (problems.isEmpty) {
      valid.add(r);
    } else {
      print('${r.id}: ${problems.join('; ')}');
    }
  }
  print('Перевірено лічильником-замиканням: $processedCount');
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

  final expensive = valid.where(costAbove(expensiveThreshold));
  print(
    'Дорожчі за $expensiveThreshold грн: '
    '${expensive.map((r) => r.id).join(', ')}',
  );
  final march = valid.where(inMonth(2026, 3));
  print('Показань за березень: ${march.length}');

  print('\nЗа датою (нові спершу):');
  for (final r in sortedBy(valid, byDate, ascending: false).take(3)) {
    print('${r.id} ${r.date.toIso8601String().substring(0, 10)}');
  }

  print('\nНомери лічильників (масковані) і вік показань:');
  final today = DateTime.now();
  final seen = <String>{};
  for (final r in valid.where((r) => seen.add(r.meterNo))) {
    print(
      '${r.service.padRight(11)} ${maskMeterNo(r.meterNo)} '
      'перше показання ${ageInDays(r, now: today)} днів тому',
    );
  }

  final electricity = sortedBy(byService(valid, 'electricity'), byDate);
  final [..., beforeLast, last] = electricity;
  final wholePeriod = periodBetween(electricity.first, last);
  final daily = dailyConsumption(last, periodBetween(beforeLast, last));
  print(
    '\nЕлектроенергія: між першим і останнім показанням '
    '${wholePeriod.inDays} днів, середньодобово за останній період '
    '${daily.toStringAsFixed(2)} кВт·год',
  );

  print('');
  print(buildReport(valid, topCount: 3));
}
