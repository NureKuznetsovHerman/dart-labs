import 'package:meter_readings/async_repository.dart';
import 'package:meter_readings/data.dart';
import 'package:meter_readings/meter_reading.dart';
import 'package:meter_readings/repository_event.dart';
import 'package:meter_readings/stream_demos.dart';
import 'package:test/test.dart';

void main() {
  late AsyncRepository<MeterReading> repo;
  final first = MeterReading.fromCsv(rawReadings[0]);
  final second = MeterReading.fromCsv(rawReadings[1]);

  setUp(() {
    repo = AsyncRepository(
      latency: Duration.zero,
      streamInterval: Duration.zero,
    );
  });

  group('AsyncRepository: операції Future', () {
    test('save() і load() повертають збережене показання', () async {
      await repo.save(first);
      expect(await repo.load(first.id), equals(first));
    });

    test('load() повертає null для відсутнього id', () async {
      expect(await repo.load('R999'), isNull);
    });

    test('save() з тим самим id замінює елемент', () async {
      await repo.save(first);
      await repo.save(first);
      expect(await repo.loadAll(), hasLength(1));
    });

    test('delete() видаляє наявний елемент', () async {
      await repo.save(first);
      await repo.delete(first.id);
      expect(await repo.load(first.id), isNull);
    });

    test('delete() відсутнього елемента завершується помилкою', () async {
      await expectLater(
        repo.delete('R999'),
        throwsA(isA<ItemNotFoundException>().having((e) => e.id, 'id', 'R999')),
      );
    });

    test('без await елемент ще не збережено', () async {
      final pending = repo.save(first);
      expect(repo.length, 0);
      await pending;
      expect(repo.length, 1);
    });
  });

  group('AsyncRepository: потоки', () {
    test('watchAll() видає елементи в порядку додавання', () async {
      await repo.save(first);
      await repo.save(second);
      await expectLater(
        repo.watchAll(),
        emitsInOrder([first, second, emitsDone]),
      );
    });

    test('events: порядок подій додавання, оновлення, видалення', () async {
      await repo.save(first);
      await repo.save(first);
      await repo.delete(first.id);
      repo.close();
      await expectLater(
        repo.events,
        emitsInOrder([
          isA<ItemAdded<MeterReading>>(),
          isA<ItemUpdated<MeterReading>>(),
          isA<ItemRemoved<MeterReading>>().having((e) => e.id, 'id', 'R001'),
          emitsDone,
        ]),
      );
    });

    test('events: повторна підписка кидає StateError', () {
      repo.events.listen(null);
      expect(() => repo.events.listen(null), throwsStateError);
    });
  });

  group('readingsFromLines', () {
    test('помилка посередині не закриває потік', () async {
      await expectLater(
        readingsFromLines([rawReadings[0], rawReadings[14], rawReadings[1]]),
        emitsInOrder([
          first,
          emitsError(isA<FormatException>()),
          second,
          emitsDone,
        ]),
      );
    });

    test('конвеєр where/map/take обирає лише потрібне', () async {
      final ids = await readingsFromLines(rawReadings.take(10))
          .where((r) => r.cost > 1000)
          .map((r) => r.id)
          .take(2)
          .toList();
      expect(ids, ['R001', 'R006']);
    });
  });
}
