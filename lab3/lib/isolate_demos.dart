/// Демонстрація винесення важкого обчислення в ізолят.
library;

import 'dart:async';

import 'future_demos.dart';
import 'heavy_computation.dart';

/// Період «таймера інтерфейсу», за яким видно, чи заблоковано цикл подій.
const tickPeriod = Duration(milliseconds: 50);

/// Вимірює обчислення в головному ізоляті й через [aggregateInIsolate].
///
/// Паралельно працює періодичний таймер: якщо головний ізолят зайнятий
/// синхронним обчисленням, таймер не спрацьовує.
Future<({Duration main, Duration isolate})> demoIsolate(
  Log log, {
  int count = syntheticReadingsCount,
}) async {
  var ticks = 0;
  final timer = Timer.periodic(tickPeriod, (_) => ticks++);
  final watch = Stopwatch()..start();
  // Дати таймеру шанс запуститися до початку обчислення.
  await Future<void>.delayed(Duration.zero);

  final sync = aggregateSynthetic(count);
  final mainTime = watch.elapsed;
  final ticksDuringSync = ticks;
  log(
    'Головний ізолят: ${mainTime.inMilliseconds} мс, '
    'спрацювань таймера за цей час: $ticksDuringSync',
  );

  ticks = 0;
  watch
    ..reset()
    ..start();
  final background = await aggregateInIsolate(count);
  final isolateTime = watch.elapsed;
  log(
    'Isolate.run:     ${isolateTime.inMilliseconds} мс, '
    'спрацювань таймера за цей час: $ticks',
  );
  timer.cancel();
  log(
    'Результати однакові: ${sync == background} '
    '(${background.count} показань, '
    '${background.totalCost.toStringAsFixed(0)} грн)',
  );
  return (main: mainTime, isolate: isolateTime);
}

/// Показує, що зміна глобальної змінної в ізоляті не видна в головному.
Future<void> demoIsolateGlobal(Log log) async {
  final seenInside = await mutateGlobalInIsolate();
  log(
    'Усередині ізоляту змінна = $seenInside, '
    'у головному ізоляті = $isolateExperimentCounter',
  );
}
