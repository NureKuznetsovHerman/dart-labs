import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meter_readings/meter_readings.dart';
import 'package:test/test.dart';

/// Відповідь у форматі API НБУ.
final _usdJson = jsonEncode([
  {
    'r030': 840,
    'txt': 'Долар США',
    'rate': 41.735,
    'cc': 'USD',
    'exchangedate': '07.12.2026',
  },
]);

ExchangeRatesClient _clientReturning(http.Response response) =>
    ExchangeRatesClient(MockClient((request) async => response));

void main() {
  group('ExchangeRatesClient', () {
    test('перетворює відповідь API на ExchangeRate', () async {
      Uri? requested;
      final client = ExchangeRatesClient(
        MockClient((request) async {
          requested = request.url;
          return http.Response.bytes(utf8.encode(_usdJson), 200);
        }),
      );
      final rate = await client.fetchRate('USD');
      expect(rate.code, 'USD');
      expect(rate.rate, closeTo(41.735, 1e-9));
      expect(rate.date, DateTime(2026, 12, 7));
      expect(requested?.queryParameters['valcode'], 'USD');
    });

    test('відсутність з\'єднання → FailureKind.network', () async {
      final client = ExchangeRatesClient(
        MockClient((_) => throw http.ClientException('Connection refused')),
      );
      await expectLater(
        client.fetchRate('USD'),
        throwsA(
          isA<RatesException>().having(
            (e) => e.kind,
            'kind',
            FailureKind.network,
          ),
        ),
      );
    });

    test('код 503 → FailureKind.httpStatus', () async {
      await expectLater(
        _clientReturning(http.Response('down', 503)).fetchRate('USD'),
        throwsA(
          isA<RatesException>().having(
            (e) => e.kind,
            'kind',
            FailureKind.httpStatus,
          ),
        ),
      );
    });

    test('HTML замість JSON → FailureKind.badBody', () async {
      await expectLater(
        _clientReturning(http.Response('<html></html>', 200)).fetchRate('USD'),
        throwsA(
          isA<RatesException>().having(
            (e) => e.kind,
            'kind',
            FailureKind.badBody,
          ),
        ),
      );
    });

    test('поле неочікуваного типу → FailureKind.badBody', () async {
      final body = jsonEncode([
        {
          'cc': 'USD',
          'txt': 'Долар США',
          'rate': 'багато',
          'exchangedate': '07.12.2026',
        },
      ]);
      await expectLater(
        _clientReturning(http.Response.bytes(utf8.encode(body), 200))
            .fetchRate('USD'),
        throwsA(isA<RatesException>()),
      );
    });
  });
}
