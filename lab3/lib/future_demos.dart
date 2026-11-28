/// Демонстрації роботи з Future: забутий await, послідовне й одночасне
/// виконання, помилки групи операцій, неспіймана асинхронна помилка.
library;

import 'dart:async';

import 'async_repository.dart';
import 'meter_reading.dart';
import 'service_type.dart';

/// Функція виведення повідомлень демонстрацій (у тестах її підмінюють).
typedef Log = void Function(String message);

/// Тривалість однієї «повільної» операції в демонстраціях.
const slowOperation = Duration(milliseconds: 500);

/// Довідкові тарифи, які «повертає віддалене джерело».
const _tariffs = {
  ServiceType.electricity: 4.32,
  ServiceType.coldWater: 38.28,
  ServiceType.gas: 7.96,
};

/// Імітує запит тарифу для [service] тривалістю [slowOperation].
///
/// Якщо [fail] — завершується помилкою [StateError].
Future<double> fetchTariff(ServiceType service, {bool fail = false}) async {
  await Future<void>.delayed(slowOperation);
  if (fail) throw StateError('тариф «${service.label}» недоступний');
  return _tariffs[service] ?? 0;
}

/// Показує, що змінюється, якщо забути `await` перед [AsyncRepository.save].
Future<void> demoForgottenAwait(
  AsyncRepository<MeterReading> repo,
  MeterReading reading,
  Log log,
) async {
  // Навмисна помилка для демонстрації: лінт unawaited_futures підсвічує
  // цей рядок, тому попередження придушено з поясненням.
  // ignore: unawaited_futures
  repo.save(reading);
  log('Без await: одразу після save() у сховищі ${repo.length} елементів');
  await repo.save(reading);
  log('З await:   після save() у сховищі ${repo.length} елементів');
}

/// Порівнює послідовне й одночасне виконання трьох операцій по 500 мс.
///
/// Повертає запис із тривалостями обох варіантів.
Future<({Duration sequential, Duration parallel})> demoSequentialVsParallel(
  Log log,
) async {
  final watch = Stopwatch()..start();
  await fetchTariff(ServiceType.electricity);
  await fetchTariff(ServiceType.coldWater);
  await fetchTariff(ServiceType.gas);
  final sequential = watch.elapsed;

  watch
    ..reset()
    ..start();
  await Future.wait([
    fetchTariff(ServiceType.electricity),
    fetchTariff(ServiceType.coldWater),
    fetchTariff(ServiceType.gas),
  ]);
  final parallel = watch.elapsed;
  log('Послідовно (три await):  ${sequential.inMilliseconds} мс');
  log('Одночасно (Future.wait): ${parallel.inMilliseconds} мс');
  return (sequential: sequential, parallel: parallel);
}

/// Обробляє помилку однієї з трьох одночасних операцій двома способами.
Future<void> demoGroupErrors(Log log) async {
  try {
    await Future.wait([
      fetchTariff(ServiceType.electricity),
      fetchTariff(ServiceType.coldWater, fail: true),
      fetchTariff(ServiceType.gas),
    ]);
  } on StateError catch (e) {
    log(
      'Future.wait: спіймано лише помилку «${e.message}», '
      'результати успішних операцій втрачено',
    );
  }

  try {
    await [
      fetchTariff(ServiceType.electricity),
      fetchTariff(ServiceType.coldWater, fail: true),
      fetchTariff(ServiceType.gas),
    ].wait;
  } on ParallelWaitError<List<double?>, List<AsyncError?>> catch (e) {
    log('.wait: значення ${e.values}');
    final failed = [
      for (final (i, error) in e.errors.indexed)
        if (error != null) 'операція $i: ${error.error}',
    ];
    log('.wait: помилки ${failed.join('; ')}');
  }
}

/// Асинхронна операція, яка завершується помилкою.
Future<void> failingSave() async {
  await Future<void>.delayed(Duration.zero);
  throw StateError('збій запису');
}

/// Відтворює неспійману асинхронну помилку: `try/catch` навколо виклику
/// без `await` її не ловить, і вона потрапляє до обробника зони.
Future<void> demoUncaughtError(Log log) async {
  final zoneDone = Completer<void>();
  runZonedGuarded(
    () {
      try {
        // Навмисно без await (лінт discarded_futures придушено): виняток
        // виникне пізніше, коли цей блок try уже завершиться.
        // ignore: discarded_futures
        failingSave();
        log('try/catch завершився, нічого не спіймавши');
      } on StateError catch (e) {
        log('catch спіймав: $e');
      }
    },
    (error, stack) {
      log('Обробник зони отримав неспійману помилку: $error');
      zoneDone.complete();
    },
  );
  await zoneDone.future;
}
