import 'package:meter_readings/heavy_computation.dart';
import 'package:test/test.dart';

void main() {
  group('Важке обчислення', () {
    test(
      'Isolate.run дає той самий результат, що й синхронний виклик',
      () async {
        const count = 100000;
        expect(await aggregateInIsolate(count), aggregateSynthetic(count));
      },
    );

    test('зміна глобальної змінної в ізоляті не видна в головному', () async {
      expect(await mutateGlobalInIsolate(), 42);
      expect(isolateExperimentCounter, 0);
    });

    test('порожній набір дає нульовий підсумок', () {
      expect(aggregateSynthetic(0), (
        count: 0,
        totalCost: 0.0,
        maxConsumption: 0,
      ));
    });
  });
}
