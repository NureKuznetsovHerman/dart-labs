import 'package:meter_readings/async_repository.dart';
import 'package:meter_readings/data.dart';
import 'package:meter_readings/future_demos.dart';
import 'package:meter_readings/isolate_demos.dart';
import 'package:meter_readings/meter_reading.dart';
import 'package:meter_readings/parsing.dart';
import 'package:meter_readings/stream_demos.dart';

/// Точка входу: демонстрація асинхронної та паралельної обробки показань.
Future<void> main() async {
  final (readings, _) = parseAll(rawReadings);
  final valid = readings.where((r) => r.validate().isEmpty).toList();

  _section('1. Забутий await');
  await demoForgottenAwait(AsyncRepository(), valid.first, print);

  _section('2. Послідовно чи одночасно: три операції по 500 мс');
  await demoSequentialVsParallel(print);

  _section('3. Помилка в групі операцій: Future.wait і .wait');
  await demoGroupErrors(print);

  _section('4. Неспіймана асинхронна помилка');
  await demoUncaughtError(print);

  final repo = AsyncRepository<MeterReading>();
  for (final r in valid) {
    await repo.save(r);
  }
  // Події збережених вище показань не потрібні цій демонстрації.
  repo.events.listen(null);

  _section('5. Генератор async* і await for');
  await demoAwaitFor(repo, print);

  _section('6. Лінивість генератора');
  await demoLaziness(valid, print);

  _section('7. StreamController: події до підписки, явне скасування');
  await demoBufferedEvents(AsyncRepository(), valid, print);

  final sample = [
    for (final i in [12, 14, 13, 15, 19]) rawReadings[i],
  ];
  _section('8. Помилка посередині потоку');
  await demoStreamErrors(sample, print);

  _section('9. Одноразова підписка й широкомовний потік');
  await demoSingleVsBroadcast(sample, print);

  _section('10. Конвеєр where → map → take');
  await demoPipeline(repo, print);

  _section('11. Ізолят');
  await demoIsolate(print);
  await demoIsolateGlobal(print);
  repo.close();
}

void _section(String title) => print('\n--- $title ---');
