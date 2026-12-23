/// Клієнт відкритого API курсів валют Національного банку України.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../model/exchange_rate.dart';

/// Базова адреса API НБУ (ключ автентифікації не потрібен).
final nbuBaseUri = Uri.parse(
  'https://bank.gov.ua/NBUStatService/v1/statdirectory/exchange',
);

/// Найбільший час очікування відповіді.
const requestTimeout = Duration(seconds: 10);

/// Рівень, на якому сталася відмова мережевої взаємодії.
enum FailureKind {
  /// Немає з'єднання: DNS, відмова в підключенні, тайм-аут.
  network,

  /// Сервер відповів кодом, відмінним від 2xx.
  httpStatus,

  /// Відповідь отримано, але тіло не відповідає очікуваному формату.
  badBody,
}

/// Виняток клієнта курсів із зазначенням рівня відмови [kind].
class RatesException implements Exception {
  /// Створює виняток.
  const RatesException(this.kind, this.message);

  /// Рівень відмови.
  final FailureKind kind;

  /// Опис для користувача.
  final String message;

  @override
  String toString() => 'RatesException(${kind.name}): $message';
}

/// Отримує курси валют через переданий [http.Client].
///
/// Клієнт передається ззовні: це дозволяє використати один `http.Client`
/// для кількох запитів до того самого хоста і підмінити мережу в тестах
/// (`MockClient`). Закриває клієнт той, хто його створив.
class ExchangeRatesClient {
  /// Створює клієнт поверх [client] з базовою адресою [baseUri].
  ExchangeRatesClient(this.client, {Uri? baseUri})
    : baseUri = baseUri ?? nbuBaseUri;

  /// HTTP-клієнт для запитів.
  final http.Client client;

  /// Адреса ресурсу курсів.
  final Uri baseUri;

  /// Повертає курс валюти з кодом [code] (`USD`, `EUR`, ...).
  ///
  /// Кидає [RatesException] з відповідним [FailureKind].
  Future<ExchangeRate> fetchRate(String code) async {
    final uri = baseUri.replace(
      queryParameters: {
        ...baseUri.queryParameters,
        'valcode': code,
        'json': '',
      },
    );
    final http.Response response;
    try {
      response = await client.get(uri).timeout(requestTimeout);
    } on SocketException catch (e) {
      throw RatesException(
        FailureKind.network,
        'немає з\'єднання: ${e.message}',
      );
    } on http.ClientException catch (e) {
      throw RatesException(
        FailureKind.network,
        'помилка з\'єднання: ${e.message}',
      );
    } on TimeoutException {
      throw const RatesException(
        FailureKind.network,
        'час очікування вичерпано',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RatesException(
        FailureKind.httpStatus,
        'сервер відповів кодом ${response.statusCode}',
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List<Object?> || decoded.isEmpty) {
        throw const FormatException('очікувався непорожній JSON-масив');
      }
      return ExchangeRate.fromJson(decoded.first as Map<String, Object?>);
    } on FormatException catch (e) {
      throw RatesException(
        FailureKind.badBody,
        'некоректна відповідь: ${e.message}',
      );
    } on TypeError {
      throw const RatesException(
        FailureKind.badBody,
        'некоректна відповідь: поля неочікуваного типу',
      );
    }
  }

  /// Повертає курси для кількох валют [codes] послідовно через один клієнт.
  Future<List<ExchangeRate>> fetchRates(Iterable<String> codes) async => [
    for (final code in codes) await fetchRate(code),
  ];
}
