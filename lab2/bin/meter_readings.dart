import 'package:meter_readings/data.dart';
import 'package:meter_readings/extensions.dart';
import 'package:meter_readings/meter.dart';
import 'package:meter_readings/meter_reading.dart';
import 'package:meter_readings/payment.dart';
import 'package:meter_readings/repository.dart';
import 'package:meter_readings/service_type.dart';
import 'package:meter_readings/tariff.dart';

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

  const plans = <Tariff>[
    FlatTariff(4.32),
    TieredTariff(100, 2.64, 4.32),
    SubsidizedTariff(4.32, 25),
    FixedFeeTariff(80, 3.9),
  ];
  print('\nВартість ${first.service.format(first.consumption)} за тарифами:');
  for (final plan in plans) {
    print(
      '  ${describeTariff(plan)}: '
      '${plan.costFor(first.consumption).toStringAsFixed(2)} грн',
    );
  }

  final repo = Repository<MeterReading>()..addAll(readings);
  print('\nУ сховищі ${repo.length} показань, R006: ${repo.findById('R006')}');
  final payment = Payment(
    'P001',
    ServiceType.gas,
    967.94,
    DateTime(2026, 2, 10),
  );
  print('Домішка Dated: ${repo.findById('R003')?.stamp} / ${payment.stamp}');
  print(
    'Вартість газу: ${repo.all.forService(ServiceType.gas).totalCost.toStringAsFixed(2)} грн',
  );
}
