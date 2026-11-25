import 'package:meter_readings/assessment.dart';
import 'package:meter_readings/data.dart';
import 'package:meter_readings/extensions.dart';
import 'package:meter_readings/meter.dart';
import 'package:meter_readings/meter_reading.dart';
import 'package:meter_readings/parsing.dart';
import 'package:meter_readings/payment.dart';
import 'package:meter_readings/report.dart';
import 'package:meter_readings/repository.dart';
import 'package:meter_readings/service_type.dart';
import 'package:meter_readings/tariff.dart';

/// Тарифні плани для порівняння вартості електроенергії.
const tariffPlans = <Tariff>[
  FlatTariff(4.32),
  TieredTariff(100, 2.64, 4.32),
  SubsidizedTariff(4.32, 25),
  FixedFeeTariff(80, 3.9),
];

/// Точка входу: об'єктна модель показань лічильників.
void main() {
  _section('1. Розбір рядків у об\'єкти');
  final (readings, errors) = parseAll(rawReadings);
  print('Розібрано: ${readings.length}, помилок: ${errors.length}');
  errors.forEach(print);
  try {
    MeterReading.fromCsv(rawReadings[14]);
  } on FormatException catch (e) {
    print('fromCsv кидає FormatException: ${e.message}');
  }

  _section('2. Валідація');
  final repo = Repository<MeterReading>();
  for (final r in readings) {
    final problems = r.validate();
    if (problems.isEmpty) {
      repo.add(r);
    } else {
      print('${r.id}: ${problems.join('; ')}');
    }
  }
  print('У сховищі коректних показань: ${repo.length}');

  _section('3. Фабричний конструктор із кешем');
  final m1 = Meter('EL-104233', ServiceType.electricity);
  final m2 = repo.findById('R001')?.meter;
  print('$m1; той самий об\'єкт: ${identical(m1, m2)}');
  print('Лічильників у кеші: ${Meter.cachedCount}');

  _section('4. Рівність за значенням і Set');
  final first = MeterReading.fromCsv(rawReadings.first);
  final twin = MeterReading.fromCsv(rawReadings.first);
  print(
    '== ${first == twin}, identical ${identical(first, twin)}, '
    'розмір Set: ${{first, twin}.length}',
  );

  _section('5. Запечатана ієрархія тарифів');
  print('Споживання ${first.service.format(first.consumption)}:');
  for (final plan in tariffPlans) {
    print(
      '  ${describeTariff(plan)}: '
      '${plan.costFor(first.consumption).toStringAsFixed(2)} грн',
    );
  }

  _section('6. Домішка Dated у двох гілках ієрархії');
  final payment = Payment(
    'P001',
    ServiceType.gas,
    967.94,
    DateTime(2026, 2, 10),
  );
  final gas = repo.findById('R003');
  print('${gas?.stamp}, період ${gas?.billingPeriod}');
  print('$payment, вік ${payment.ageInDays(now: DateTime(2026, 12, 6))} днів');

  _section('7. Розширення, записи, патерни');
  final all = repo.all.toList();
  final (:min, :max, :average) = all.costRange();
  print(
    'Вартість: мін ${min.toStringAsFixed(2)}, макс ${max.toStringAsFixed(2)}, '
    'середня ${average.toStringAsFixed(2)} грн',
  );
  for (final r in all) {
    print('${r.id} ${r.service.label.padRight(14)} ${assess(r)}');
  }

  _section('8. Звіт');
  print(buildReport(all, topCount: 3));
}

void _section(String title) => print('\n--- $title ---');
