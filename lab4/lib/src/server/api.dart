/// HTTP-сервіс на основі `shelf`: маршрути, обробники, проміжні обробники.
library;

import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../model/meter_reading.dart';
import '../model/service_type.dart';
import '../storage/async_repository.dart';

/// Заголовки JSON-відповіді з явним кодуванням UTF-8.
const jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

/// Функція журналювання повідомлень сервісу.
typedef ServerLog = void Function(String message);

/// Формує JSON-відповідь із кодом [status] і тілом [body].
Response jsonResponse(
  Object? body, {
  int status = 200,
  Map<String, String>? headers,
}) => Response(
  status,
  body: jsonEncode(body),
  headers: {...jsonHeaders, ...?headers},
  encoding: utf8,
);

/// Формує JSON-відповідь з помилкою: `{"error": message, "details": [...]}`.
Response jsonError(int status, String message, [List<String>? details]) =>
    jsonResponse({'error': message, 'details': ?details}, status: status);

/// Проміжний обробник журналювання: метод, шлях, код відповіді, тривалість.
Middleware requestLogger(ServerLog log) =>
    (innerHandler) => (request) async {
      final watch = Stopwatch()..start();
      final response = await innerHandler(request);
      log(
        '${DateTime.now().toIso8601String()} '
        '${request.method} /${request.url} → ${response.statusCode} '
        '(${watch.elapsedMilliseconds} мс)',
      );
      return response;
    };

/// Будує маршрутизатор API показань поверх сховища [repo].
///
/// * `GET /items?service=&month=&minCost=` — перелік із фільтрацією;
/// * `GET /items/<id>` — одне показання або 404;
/// * `POST /items` — створення; 400 для некоректного тіла, 409 для
///   наявного `id`.
Router buildRouter(AsyncRepository<MeterReading> repo) {
  final router = Router(
    notFoundHandler: (_) => jsonError(404, 'маршрут не знайдено'),
  );

  router.get('/items', (Request request) async {
    final query = request.url.queryParameters;
    final serviceCode = query['service'];
    final service = serviceCode == null
        ? null
        : ServiceType.fromCode(serviceCode);
    if (serviceCode != null && service == null) {
      return jsonError(400, 'невідома послуга «$serviceCode»');
    }
    final minCostText = query['minCost'];
    final minCost = minCostText == null ? null : double.tryParse(minCostText);
    if (minCostText != null && minCost == null) {
      return jsonError(400, 'minCost має бути числом');
    }
    final month = query['month'];
    final items = (await repo.loadAll()).where(
      (r) =>
          (service == null || r.service == service) &&
          (month == null || r.billingPeriod == month) &&
          (minCost == null || r.cost >= minCost),
    );
    return jsonResponse([for (final r in items) r.toJson()]);
  });

  router.get('/items/<id>', (Request request, String id) async {
    final reading = await repo.load(id);
    return reading == null
        ? jsonError(404, 'показання «$id» не знайдено')
        : jsonResponse(reading.toJson());
  });

  router.post('/items', (Request request) async {
    final MeterReading reading;
    try {
      final decoded = jsonDecode(await request.readAsString());
      if (decoded is! Map<String, Object?>) {
        return jsonError(400, 'тіло запиту має бути JSON-об\'єктом');
      }
      reading = MeterReading.fromJson(decoded);
    } on FormatException catch (e) {
      return jsonError(400, 'некоректне тіло запиту: ${e.message}');
    } on TypeError {
      return jsonError(
        400,
        'бракує обов\'язкових полів або їхній тип неправильний',
      );
    }
    final problems = reading.validate();
    if (problems.isNotEmpty) {
      return jsonError(400, 'показання не пройшло перевірку', problems);
    }
    if (await repo.load(reading.id) != null) {
      return jsonError(409, 'показання «${reading.id}» уже існує');
    }
    await repo.save(reading);
    return jsonResponse(
      reading.toJson(),
      status: 201,
      headers: {'location': '/items/${reading.id}'},
    );
  });

  return router;
}

/// Повний обробник сервісу: журналювання + маршрутизатор.
Handler buildHandler(AsyncRepository<MeterReading> repo, {ServerLog? log}) =>
    const Pipeline()
        .addMiddleware(requestLogger(log ?? print))
        .addHandler(buildRouter(repo).call);
