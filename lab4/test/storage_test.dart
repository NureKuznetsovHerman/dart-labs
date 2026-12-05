import 'dart:io';

import 'package:meter_readings/meter_readings.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  final reading = MeterReading.fromCsv(rawReadings.first);
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meter_readings_test');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('JSON-серіалізація', () {
    test('toJson → fromJson повертає рівний об\'єкт', () {
      expect(MeterReading.fromJson(reading.toJson()), equals(reading));
    });

    test('fromJson з полем неправильного типу кидає TypeError', () {
      final json = reading.toJson()..['previous'] = 'багато';
      expect(() => MeterReading.fromJson(json), throwsA(isA<TypeError>()));
    });

    test('fromJson з невідомою послугою кидає FormatException', () {
      final json = reading.toJson()..['service'] = 'internet';
      expect(() => MeterReading.fromJson(json), throwsFormatException);
    });
  });

  group('JsonFileStore', () {
    test('save() і load() зберігають дані у файлі', () async {
      final store = JsonFileStore(p.join(tempDir.path, 'nested'));
      await store.save([reading]);
      expect(await File(store.path).exists(), isTrue);
      expect(await store.load(), [reading]);
    });

    test('load() без файлу повертає порожній список', () async {
      expect(await JsonFileStore(tempDir.path).load(), isEmpty);
    });
  });

  group('importCsv', () {
    test('читає файл порядково, пропускає коментарі, звітує помилки', () async {
      final file = File(p.join(tempDir.path, 'in.csv'));
      await file.writeAsString(
        [
          '# коментар',
          rawReadings[0],
          '',
          rawReadings[14],
          rawReadings[1],
        ].join('\n'),
      );
      final lines = await importCsv(file.path).toList();
      expect(lines.map((l) => l.lineNo), [2, 4, 5]);
      expect(lines.where((l) => l.reading != null), hasLength(2));
      expect(lines[1].error, contains('полів'));
    });
  });
}
