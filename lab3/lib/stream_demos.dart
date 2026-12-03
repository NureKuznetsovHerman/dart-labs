/// Демонстрації роботи з потоками даних (Stream).
library;

import 'dart:async';

import 'async_repository.dart';
import 'future_demos.dart';
import 'meter_reading.dart';
import 'service_type.dart';

/// Пауза, протягом якої перевіряється лінивість генератора.
const lazinessPause = Duration(milliseconds: 200);

/// Перетворює CSV-рядки [lines] на потік показань одноразової підписки.
///
/// Пошкоджений рядок стає подією-помилкою [FormatException], але потік
/// після неї не закривається. Дані починають надходити лише після
/// підписки (`onListen`).
Stream<MeterReading> readingsFromLines(Iterable<String> lines) {
  final controller = StreamController<MeterReading>();
  controller.onListen = () {
    for (final line in lines) {
      switch (MeterReading.tryParse(line)) {
        case (reading: final MeterReading r, error: _):
          controller.add(r);
        case (reading: null, :final error):
          controller.addError(FormatException(error ?? 'помилка', line));
      }
    }
    unawaited(controller.close());
  };
  return controller.stream;
}

/// Генератор показань з «трасуванням» початку тіла.
Stream<MeterReading> tracedReadings(
  List<MeterReading> items,
  Log log, {
  Duration interval = defaultStreamInterval,
}) async* {
  log('>>> тіло генератора почало виконуватися');
  for (final item in items) {
    await Future<void>.delayed(interval);
    yield item;
  }
}

/// Споживає генератор [AsyncRepository.watchAll] через `await for`.
Future<void> demoAwaitFor(AsyncRepository<MeterReading> repo, Log log) async {
  await for (final r in repo.watchAll().take(4)) {
    log('отримано ${r.id} (${r.service.label})');
  }
}

/// Доводить лінивість генератора `async*`.
Future<void> demoLaziness(List<MeterReading> items, Log log) async {
  final stream = tracedReadings(items, log);
  log('потік створено, чекаємо ${lazinessPause.inMilliseconds} мс...');
  await Future<void>.delayed(lazinessPause);
  log('пауза минула — тіло генератора ще не виконувалось; підписуємося');
  await for (final r in stream.take(2)) {
    log('отримано ${r.id}');
  }
}

/// Додає три події до появи слухача й показує, що вони не загубилися;
/// підписка зберігається та явно скасовується.
Future<void> demoBufferedEvents(
  AsyncRepository<MeterReading> repo,
  List<MeterReading> items,
  Log log,
) async {
  final [a, b, c, ...] = items;
  await repo.save(a);
  await repo.save(b);
  await repo.delete(a.id);
  log('три події додано, слухача ще немає');

  final received = Completer<void>();
  var count = 0;
  final StreamSubscription<Object> subscription = repo.events.listen((event) {
    log('подія: $event');
    if (++count == 3) received.complete();
  });
  await received.future;
  await subscription.cancel();
  log('підписку скасовано явно');
  await repo.save(c);
  log('подію після скасування ніхто не отримав (у сховищі ${repo.length})');
}

/// Порівнює `await for` і `listen(cancelOnError: false)` для потоку з
/// помилкою посередині.
Future<void> demoStreamErrors(List<String> lines, Log log) async {
  final viaAwaitFor = <String>[];
  try {
    await for (final r in readingsFromLines(lines)) {
      viaAwaitFor.add(r.id);
    }
  } on FormatException catch (e) {
    viaAwaitFor.add('помилка(${e.message})');
  }
  log('await for: ${viaAwaitFor.join(', ')} — далі потік не читається');

  final viaListen = <String>[];
  final done = Completer<void>();
  final subscription = readingsFromLines(lines).listen(
    (r) => viaListen.add(r.id),
    onError: (Object e) => viaListen.add('помилка'),
    onDone: done.complete,
    cancelOnError: false,
  );
  await done.future;
  await subscription.cancel();
  log('listen(cancelOnError: false): ${viaListen.join(', ')}');
}

/// Пробує підписатися двічі на потік одноразової підписки й на
/// широкомовний потік.
Future<void> demoSingleVsBroadcast(List<String> lines, Log log) async {
  final single = readingsFromLines(lines);
  final first = single.listen(null, onError: (Object _) {});
  try {
    single.listen(null);
  } on StateError catch (e) {
    log('одноразова підписка, друга спроба: $e');
  }
  await first.cancel();

  final broadcast = readingsFromLines(lines).asBroadcastStream();
  final s1 = broadcast.listen(null, onError: (Object _) {});
  final s2 = broadcast.listen(null, onError: (Object _) {});
  log('широкомовний потік: дві підписки створено без помилки');
  await Future.wait([s1.cancel(), s2.cancel()]);
}

/// Конвеєр трансформації потоку: where → map → take.
Future<void> demoPipeline(AsyncRepository<MeterReading> repo, Log log) async {
  final lines = repo
      .watchAll()
      .where((r) => r.service == ServiceType.electricity)
      .map(
        (r) =>
            '${r.billingPeriod}: ${r.service.format(r.consumption)}, '
            '${r.cost.toStringAsFixed(2)} грн',
      )
      .take(3);
  await for (final line in lines) {
    log(line);
  }
}
