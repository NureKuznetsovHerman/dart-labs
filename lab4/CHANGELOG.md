# Журнал змін

Формат — [Keep a Changelog](https://keepachangelog.com/uk/1.1.0/),
нумерація версій — [семантична](https://semver.org/lang/uk/).

## [1.0.0] — лабораторна робота 4

### Додано
- Канонічна структура пакета: реалізація в `lib/src/`, фасад
  `lib/meter_readings.dart`, у `bin/` лише точки входу.
- Застосунок командного рядка (`package:args`): команди `list`, `import`,
  `add`, `stats`, `rates`; опції `--data-dir`, `--api-url`, `--service`,
  `--month`, `--currency`, `--line`, `--dry-run`, `--help`.
- Збереження показань у `data/readings.json` (`toJson`/`fromJson` вручну,
  шляхи через `package:path`).
- Потоковий імпорт великих CSV-файлів через `openRead()` і конвеєр декодерів;
  генератор тестового файлу `tool/generate_big_csv.dart`.
- Клієнт офіційних курсів валют НБУ (`package:http`) з обробкою трьох рівнів
  відмов; перерахунок суми звіту у валюту (`stats --currency`).
- HTTP-сервіс на `shelf`/`shelf_router`: `GET /items`, `GET /items/<id>`,
  `POST /items`, проміжний обробник журналювання, JSON у UTF-8.
- Тести серіалізації, файлового сховища, імпорту, CLI, клієнта курсів
  (мережу підмінено `MockClient`) і обробників сервісу — разом 44.

### Змінено
- Формат CSV (константи `fieldSeparator`, `expectedFieldCount`) перенесено
  з вхідних даних у модель `MeterReading`.

### Вилучено
- Демонстраційні модулі ЛР 3 (`future_demos`, `stream_demos`,
  `isolate_demos`, `heavy_computation`); їхній код доступний за тегом `lab3`.

## [0.3.0] — лабораторна робота 3
- Асинхронне сховище `AsyncRepository`, події `RepositoryEvent`, потоки,
  ізоляти; перші модульні тести.

## [0.2.0] — лабораторна робота 2
- Об'єктна модель: `MeterReading`, `ServiceType`, `Tariff`, `Meter`,
  `Payment`, домішка `Dated`, `Repository<T>`.

## [0.1.0] — лабораторна робота 1
- Розбір, перевірка й агрегація показань функціями та записами.
