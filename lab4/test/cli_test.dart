import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meter_readings/meter_readings.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;
  late StringBuffer out;
  late StringBuffer err;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meter_cli_test');
    out = StringBuffer();
    err = StringBuffer();
  });

  tearDown(() => tempDir.delete(recursive: true));

  Future<int> run(List<String> args, {http.Client Function()? client}) =>
      runCli(
        ['--data-dir', tempDir.path, ...args],
        out: out,
        err: err,
        httpClientFactory: client,
      );

  group('Розбір аргументів', () {
    test('--help друкує довідку з усіма командами й повертає 0', () async {
      expect(await run(['--help']), exitOk);
      for (final command in ['list', 'import', 'add', 'stats', 'rates']) {
        expect(out.toString(), contains(command));
      }
    });

    test('невідома опція → код 64 і повідомлення в stderr', () async {
      expect(await run(['--colour']), exitUsage);
      expect(err.toString(), contains('--colour'));
    });

    test('опція --service приймає лише відомі послуги', () {
      final results = buildParser().parse(['list', '--service', 'gas']);
      expect(results.command?.option('service'), 'gas');
      expect(
        () => buildParser().parse(['list', '--service', 'internet']),
        throwsFormatException,
      );
    });
  });

  group('Команди', () {
    test('add, потім list --month знаходить показання', () async {
      expect(await run(['add', '--line', rawReadings.first]), exitOk);
      out.clear();
      expect(await run(['list', '--month', '2026-01']), exitOk);
      expect(out.toString(), contains('R001'));
      expect(out.toString(), contains('Усього: 1'));
    });

    test('add відхиляє некоректне показання з кодом 65', () async {
      expect(await run(['add', '--line', rawReadings[18]]), exitDataError);
      expect(err.toString(), contains('тариф'));
    });

    test('import зберігає коректні рядки й повідомляє про помилки', () async {
      final csv = File(p.join(tempDir.path, 'in.csv'));
      await csv.writeAsString(rawReadings.join('\n'));
      expect(await run(['import', csv.path]), exitDataError);
      expect(out.toString(), contains('Імпортовано: 15'));
      expect(await JsonFileStore(tempDir.path).load(), hasLength(15));
    });

    test('rates використовує підмінений HTTP-клієнт', () async {
      final body = utf8.encode(
        jsonEncode([
          {
            'cc': 'EUR',
            'txt': 'Євро',
            'rate': 48.6,
            'exchangedate': '07.12.2026',
          },
        ]),
      );
      final code = await run([
        'rates',
        '-c',
        'EUR',
      ], client: () => MockClient((_) async => http.Response.bytes(body, 200)));
      expect(code, exitOk);
      expect(out.toString(), contains('EUR (Євро)'));
    });

    test('rates при помилці сервера → код 69', () async {
      final code = await run([
        'rates',
      ], client: () => MockClient((_) async => http.Response('', 500)));
      expect(code, exitUnavailable);
      expect(err.toString(), contains('httpStatus'));
    });
  });
}
