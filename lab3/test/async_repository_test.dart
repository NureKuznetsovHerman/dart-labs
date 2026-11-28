import 'package:meter_readings/async_repository.dart';
import 'package:meter_readings/data.dart';
import 'package:meter_readings/meter_reading.dart';
import 'package:test/test.dart';

void main() {
  late AsyncRepository<MeterReading> repo;
  final first = MeterReading.fromCsv(rawReadings[0]);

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
}
