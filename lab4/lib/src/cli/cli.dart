/// Застосунок командного рядка: розбір аргументів і виконання команд.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:http/http.dart' as http;

import '../model/extensions.dart';
import '../model/meter_reading.dart';
import '../model/service_type.dart';
import '../net/exchange_rates_client.dart';
import '../report/report.dart';
import '../storage/csv_importer.dart';
import '../storage/json_file_store.dart';
import '../storage/repository.dart';

/// Код завершення: успіх.
const exitOk = 0;

/// Код завершення: неправильне використання (sysexits EX_USAGE).
const exitUsage = 64;

/// Код завершення: некоректні вхідні дані (EX_DATAERR).
const exitDataError = 65;

/// Код завершення: зовнішній сервіс недоступний (EX_UNAVAILABLE).
const exitUnavailable = 69;

/// Код завершення: помилка вводу-виводу (EX_IOERR).
const exitIoError = 74;

/// Каталог даних за замовчуванням.
const defaultDataDir = 'data';

/// Валюти, курси яких показує команда `rates` за замовчуванням.
const defaultCurrencies = ['USD', 'EUR'];

/// Скільки помилок імпорту показувати детально.
const maxShownErrors = 5;

/// Назва виконуваного файлу в довідці.
const executableName = 'meter_readings';

/// Будує розбирач аргументів з усіма командами й опціями.
ArgParser buildParser() {
  final serviceCodes = [for (final s in ServiceType.values) s.code];
  return ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Показати довідку.')
    ..addOption(
      'data-dir',
      abbr: 'd',
      defaultsTo: defaultDataDir,
      valueHelp: 'шлях',
      help: 'Каталог з файлом $defaultDataFileName.',
    )
    ..addOption(
      'api-url',
      valueHelp: 'URL',
      help: 'Адреса API курсів валют (за замовчуванням — НБУ).',
    )
    ..addCommand(
      'list',
      ArgParser()
        ..addOption(
          'service',
          abbr: 's',
          allowed: serviceCodes,
          help: 'Лише показання цієї послуги.',
        )
        ..addOption(
          'month',
          abbr: 'm',
          valueHelp: 'РРРР-ММ',
          help: 'Лише показання за цей розрахунковий період.',
        ),
    )
    ..addCommand(
      'import',
      ArgParser()..addFlag(
        'dry-run',
        negatable: false,
        help: 'Лише перевірити файл, нічого не зберігаючи.',
      ),
    )
    ..addCommand(
      'add',
      ArgParser()..addOption(
        'line',
        mandatory: true,
        valueHelp: 'CSV',
        help:
            'Показання у форматі id;дата;послуга;лічильник;попер.;поточ.;тариф',
      ),
    )
    ..addCommand(
      'stats',
      ArgParser()..addOption(
        'currency',
        abbr: 'c',
        valueHelp: 'код',
        help: 'Додатково перерахувати суму у валюту за курсом НБУ.',
      ),
    )
    ..addCommand(
      'rates',
      ArgParser()..addMultiOption(
        'currency',
        abbr: 'c',
        defaultsTo: defaultCurrencies,
        valueHelp: 'код',
        help: 'Коди валют.',
      ),
    );
}

/// Текст довідки.
String usage(ArgParser parser) {
  final buffer = StringBuffer()
    ..writeln('Облік показань лічильників.')
    ..writeln()
    ..writeln('Використання: $executableName [опції] <команда> [аргументи]')
    ..writeln()
    ..writeln('Глобальні опції:')
    ..writeln(parser.usage)
    ..writeln()
    ..writeln('Команди:');
  for (final MapEntry(key: name, value: command) in parser.commands.entries) {
    buffer
      ..writeln('  ${[name, ?_commandArgs[name]].join(' ')}')
      ..writeln('    ${_commandHelp[name]}');
    if (command.options.isNotEmpty) {
      buffer.writeln(
        command.usage.split('\n').map((l) => '      $l').join('\n'),
      );
    }
  }
  return buffer.toString();
}

const _commandHelp = {
  'list': 'Вивести збережені показання.',
  'import': 'Імпортувати показання з CSV-файлу (читається потоково).',
  'add': 'Додати одне показання.',
  'stats': 'Звіт: найдорожчі показання й вартість за послугами.',
  'rates': 'Отримати офіційні курси валют НБУ.',
};

const _commandArgs = {'import': '<файл.csv>'};

/// Розбирає [arguments] і виконує команду; повертає код завершення.
///
/// Звичайний вивід пишеться в [out], помилки — в [err]. Фабрика
/// [httpClientFactory] дозволяє підмінити мережу в тестах.
Future<int> runCli(
  List<String> arguments, {
  StringSink? out,
  StringSink? err,
  http.Client Function()? httpClientFactory,
}) async {
  final o = out ?? stdout;
  final e = err ?? stderr;
  final parser = buildParser();
  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (ex) {
    e
      ..writeln('Помилка: ${ex.message}')
      ..writeln()
      ..writeln(usage(parser));
    return exitUsage;
  }

  final command = args.command;
  if (args.flag('help') || command == null) {
    (command == null && !args.flag('help') ? e : o).writeln(usage(parser));
    return args.flag('help') ? exitOk : exitUsage;
  }

  final store = JsonFileStore(args.option('data-dir') ?? defaultDataDir);
  final apiUrl = args.option('api-url');
  ExchangeRatesClient ratesClient(http.Client client) => ExchangeRatesClient(
    client,
    baseUri: apiUrl == null ? null : Uri.parse(apiUrl),
  );
  final makeClient = httpClientFactory ?? http.Client.new;

  try {
    return switch (command.name) {
      'list' => await _list(command, store, o),
      'import' => await _import(command, store, o, e),
      'add' => await _add(command, store, o, e),
      'stats' => await _stats(command, store, o, makeClient, ratesClient),
      'rates' => await _rates(command, o, makeClient, ratesClient),
      final name => _unknown(name, e),
    };
  } on RatesException catch (ex) {
    e.writeln('Помилка отримання курсів (${ex.kind.name}): ${ex.message}');
    return exitUnavailable;
  } on FileSystemException catch (ex) {
    e.writeln('Помилка файлової системи: ${ex.message} (${ex.path})');
    return exitIoError;
  } on FormatException catch (ex) {
    e.writeln('Некоректні дані: ${ex.message}');
    return exitDataError;
  }
}

int _unknown(String? name, StringSink err) {
  err.writeln('Невідома команда: $name');
  return exitUsage;
}

Future<int> _list(ArgResults cmd, JsonFileStore store, StringSink out) async {
  final service = switch (cmd.option('service')) {
    final String code => ServiceType.fromCode(code),
    null => null,
  };
  final month = cmd.option('month');
  final readings = (await store.load()).where(
    (r) =>
        (service == null || r.service == service) &&
        (month == null || r.billingPeriod == month),
  );
  for (final r in readings) {
    out.writeln(r);
  }
  out.writeln('Усього: ${readings.length}');
  return exitOk;
}

Future<int> _import(
  ArgResults cmd,
  JsonFileStore store,
  StringSink out,
  StringSink err,
) async {
  final path = cmd.rest.firstOrNull;
  if (path == null) {
    err.writeln('Вкажіть файл: $executableName import <файл.csv>');
    return exitUsage;
  }
  final dryRun = cmd.flag('dry-run');
  final repo = Repository<MeterReading>();
  if (!dryRun) repo.addAll(await store.load());
  var imported = 0;
  var failed = 0;
  await for (final (:lineNo, :reading, :error) in importCsv(path)) {
    final problems = reading?.validate() ?? [error ?? 'невідома помилка'];
    if (reading != null && problems.isEmpty) {
      imported++;
      if (!dryRun) repo.add(reading);
    } else {
      if (++failed <= maxShownErrors) {
        err.writeln('рядок $lineNo: ${problems.join('; ')}');
      }
    }
  }
  if (failed > maxShownErrors) {
    err.writeln('... і ще ${failed - maxShownErrors} помилок');
  }
  if (!dryRun) await store.save(repo.all);
  out.writeln(
    '${dryRun ? 'Перевірено' : 'Імпортовано'}: $imported, '
    'з помилками: $failed${dryRun ? '' : '; у файлі ${repo.length}'}',
  );
  return failed == 0 ? exitOk : exitDataError;
}

Future<int> _add(
  ArgResults cmd,
  JsonFileStore store,
  StringSink out,
  StringSink err,
) async {
  final line = cmd.option('line') ?? '';
  final (:reading, :error) = MeterReading.tryParse(line);
  final problems = reading?.validate() ?? [error ?? 'невідома помилка'];
  if (reading == null || problems.isNotEmpty) {
    err.writeln('Показання не додано: ${problems.join('; ')}');
    return exitDataError;
  }
  final repo = Repository<MeterReading>()
    ..addAll(await store.load())
    ..add(reading);
  await store.save(repo.all);
  out.writeln('Додано: $reading');
  return exitOk;
}

Future<int> _stats(
  ArgResults cmd,
  JsonFileStore store,
  StringSink out,
  http.Client Function() makeClient,
  ExchangeRatesClient Function(http.Client) ratesClient,
) async {
  final readings = await store.load();
  out.write(buildReport(readings, topCount: 3));
  final currency = cmd.option('currency');
  if (currency == null) return exitOk;
  final client = makeClient();
  try {
    final rate = await ratesClient(client).fetchRate(currency.toUpperCase());
    out.writeln(
      'Разом у ${rate.code}: '
      '${rate.fromUah(readings.totalCost).toStringAsFixed(2)} '
      '(курс НБУ на ${rate.date.isoDate}: ${rate.rate} грн)',
    );
  } finally {
    client.close();
  }
  return exitOk;
}

Future<int> _rates(
  ArgResults cmd,
  StringSink out,
  http.Client Function() makeClient,
  ExchangeRatesClient Function(http.Client) ratesClient,
) async {
  final codes = cmd.multiOption('currency').map((c) => c.toUpperCase());
  final client = makeClient();
  try {
    final rates = await ratesClient(client).fetchRates(codes);
    rates.forEach(out.writeln);
  } finally {
    client.close();
  }
  return exitOk;
}
