import 'dart:async';
import 'dart:io';

import 'package:meter_readings/meter_readings.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Порт за замовчуванням, якщо не задано змінну середовища `PORT`.
const defaultPort = 8080;

/// Точка входу HTTP-сервісу: лише налаштування й запуск сервера.
Future<void> main(List<String> args) async {
  final dataDir = args.isNotEmpty ? args.first : defaultDataDir;
  final store = JsonFileStore(dataDir);
  final repo = AsyncRepository<MeterReading>(latency: Duration.zero);
  for (final r in await store.load()) {
    await repo.save(r);
  }
  // Кожна зміна сховища зберігається у файл; підписка живе весь час
  // роботи сервера і скасовується під час зупинки.
  final subscription = repo.events.listen((_) async {
    await store.save(await repo.loadAll());
  });

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? defaultPort;
  final server = await io.serve(
    buildHandler(repo),
    InternetAddress.loopbackIPv4,
    port,
  );
  print(
    'Сервіс слухає http://${server.address.host}:${server.port} '
    '(дані: ${store.path})',
  );

  await ProcessSignal.sigint.watch().first;
  await server.close();
  await subscription.cancel();
  print('Сервіс зупинено');
}
