import 'package:meter_readings/assessment.dart';
import 'package:meter_readings/data.dart';
import 'package:meter_readings/meter_reading.dart';
import 'package:meter_readings/service_type.dart';
import 'package:meter_readings/tariff.dart';
import 'package:test/test.dart';

void main() {
  group('MeterReading', () {
    test('fromCsv розбирає коректний рядок', () {
      final r = MeterReading.fromCsv(rawReadings.first);
      expect(r.service, ServiceType.electricity);
      expect(r.consumption, closeTo(238.5, 1e-9));
      expect(r.cost, closeTo(1030.32, 1e-9));
    });

    test('tryParse повертає опис помилки для пошкоджених рядків', () {
      final errors = [
        14,
        15,
        16,
      ].map((i) => MeterReading.tryParse(rawReadings[i])).map((r) => r.error);
      expect(errors, everyElement(isNotNull));
    });

    test('fromCsv кидає FormatException для пошкодженого рядка', () {
      expect(
        () => MeterReading.fromCsv(rawReadings[16]),
        throwsFormatException,
      );
    });

    test('validate знаходить порушення діапазонів', () {
      final r = MeterReading.fromCsv(rawReadings[17]);
      expect(r.validate(now: DateTime(2026, 12, 6)), hasLength(2));
    });
  });

  group('Tariff', () {
    test('двоступеневий тариф рахує вартість за ступенями', () {
      const tariff = TieredTariff(100, 2, 5);
      expect(tariff.costFor(150), closeTo(100 * 2 + 50 * 5, 1e-9));
    });

    test('assess позначає перевищення норми електроенергії', () {
      final r = MeterReading.fromCsv(rawReadings[19]);
      expect(assess(r), contains('перевищено норму'));
    });
  });
}
