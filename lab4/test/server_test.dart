import 'dart:convert';

import 'package:meter_readings/meter_readings.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late AsyncRepository<MeterReading> repo;
  late Handler handler;
  late List<String> logLines;

  setUp(() async {
    repo = AsyncRepository(latency: Duration.zero);
    for (final line in rawReadings.take(6)) {
      await repo.save(MeterReading.fromCsv(line));
    }
    logLines = [];
    handler = buildHandler(repo, log: logLines.add);
  });

  Future<Response> send(String method, String path, {Object? body}) async =>
      await handler(
        Request(
          method,
          Uri.parse('http://localhost$path'),
          body: body is String
              ? body
              : (body == null ? null : jsonEncode(body)),
        ),
      );

  Future<Object?> jsonBody(Response response) async =>
      jsonDecode(await response.readAsString());

  final newReading = MeterReading.fromCsv(
    'R030;2026-11-30;gas;GS-770134;5368.2;5455.0;7.96',
  ).toJson();

  group('GET /items', () {
    test('фільтрує за послугою та повертає JSON у UTF-8', () async {
      final response = await send('GET', '/items?service=electricity');
      expect(response.statusCode, 200);
      expect(
        response.headers['content-type'],
        'application/json; charset=utf-8',
      );
      final items = await jsonBody(response) as List<Object?>;
      expect(items.map((e) => (e as Map<String, Object?>)['id']), [
        'R001',
        'R004',
      ]);
    });

    test('невідома послуга у фільтрі → 400', () async {
      final response = await send('GET', '/items?service=internet');
      expect(response.statusCode, 400);
    });
  });

  group('GET /items/<id>', () {
    test('повертає наявне показання', () async {
      final response = await send('GET', '/items/R006');
      expect(response.statusCode, 200);
      expect(
        (await jsonBody(response) as Map<String, Object?>)['service'],
        'heating',
      );
    });

    test('відсутнє показання → 404 з JSON-помилкою', () async {
      final response = await send('GET', '/items/R999');
      expect(response.statusCode, 404);
      expect(await jsonBody(response), containsPair('error', contains('R999')));
    });
  });

  group('POST /items', () {
    test('створює показання → 201 і заголовок location', () async {
      final response = await send('POST', '/items', body: newReading);
      expect(response.statusCode, 201);
      expect(response.headers['location'], '/items/R030');
      expect(await repo.load('R030'), isNotNull);
    });

    test('синтаксично некоректний JSON → 400', () async {
      final response = await send('POST', '/items', body: '{"id": "R031"');
      expect(response.statusCode, 400);
    });

    test('бракує полів → 400', () async {
      final response = await send('POST', '/items', body: {'id': 'R032'});
      expect(response.statusCode, 400);
    });

    test(
      'показання, що не пройшло перевірку → 400 з переліком причин',
      () async {
        final invalid = {...newReading, 'current': 1.0};
        final response = await send('POST', '/items', body: invalid);
        expect(response.statusCode, 400);
        expect(await jsonBody(response), containsPair('details', isNotEmpty));
      },
    );

    test('наявний id → 409', () async {
      final duplicate = MeterReading.fromCsv(rawReadings.first).toJson();
      final response = await send('POST', '/items', body: duplicate);
      expect(response.statusCode, 409);
    });
  });

  test('проміжний обробник журналює метод, шлях і код', () async {
    await send('GET', '/items/R999');
    expect(logLines.single, contains('GET /items/R999 → 404'));
  });
}
