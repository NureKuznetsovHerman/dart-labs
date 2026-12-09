# meter_readings — облік показань лічильників

Консольний застосунок і HTTP-сервіс для обліку показань лічильників
комунальних послуг: зберігає показання у JSON-файлі, імпортує великі
CSV-файли, будує звіт про вартість, перераховує суму у валюту за офіційним
курсом НБУ і надає REST API.

Наскрізний проєкт дисципліни «Програмування мовою Dart», **варіант 11 —
«Показання лічильників»** (сутність: дата, тип послуги, попереднє значення,
поточне значення, тариф). Стан: **лабораторна робота 4**. Попередні стани —
теги `lab1`, `lab2`, `lab3`.

## Встановлення та запуск

Потрібен Dart SDK 3.13 або новіший (перевірено на 3.14.2 stable).

```bash
dart pub get

# консольний застосунок
dart run bin/meter_readings.dart --help
dart run bin/meter_readings.dart import data/sample_readings.csv
dart run bin/meter_readings.dart list --service gas
dart run bin/meter_readings.dart list --month 2026-03
dart run bin/meter_readings.dart add --line "R021;2026-10-31;electricity;EL-104233;13652.3;13801.0;4.32"
dart run bin/meter_readings.dart stats --currency USD
dart run bin/meter_readings.dart rates -c USD -c EUR

# великий файл для перевірки потокового читання
dart run tool/generate_big_csv.dart 500000
dart run bin/meter_readings.dart import --dry-run build/big_readings.csv

# HTTP-сервіс (порт 8080 або змінна PORT; аргумент — каталог даних)
dart run bin/server.dart data
curl "http://localhost:8080/items?service=gas&month=2026-03"
curl http://localhost:8080/items/R006
curl -X POST http://localhost:8080/items -H "content-type: application/json" \
  -d '{"id":"R030","date":"2026-11-30","service":"gas","meterNo":"GS-770134","previous":5368.2,"current":5455.0,"tariff":7.96}'

# перевірки
dart analyze
dart test
dart compile exe bin/meter_readings.dart -o build/meter_readings
```

Коди завершення CLI: `0` — успіх, `64` — неправильні аргументи, `65` —
некоректні дані, `69` — сервіс курсів недоступний, `74` — помилка файлової
системи. Помилки пишуться в `stderr`.

### API сервісу

| Метод і шлях | Відповідь |
|---|---|
| `GET /items?service=&month=&minCost=` | `200` — масив показань; `400` — невідома послуга або нечисловий `minCost` |
| `GET /items/<id>` | `200` — показання; `404` — немає такого `id` |
| `POST /items` (JSON-об'єкт показання) | `201` + заголовок `location`; `400` — некоректний JSON, бракує полів, не пройдено перевірку (поле `details`); `409` — `id` уже існує |

Усі відповіді — `content-type: application/json; charset=utf-8`; помилки
мають вигляд `{"error": "...", "details": [...]}`.

## Структура

```
bin/
  meter_readings.dart     точка входу CLI: exitCode = await runCli(args)
  server.dart             точка входу сервісу: io.serve(buildHandler(repo))
lib/
  meter_readings.dart     фасад: лише директиви export
  src/model/              MeterReading (+toJson/fromJson), ServiceType, Tariff,
                          ExchangeRate, Meter, Payment, Dated, розширення
  src/storage/            Repository, AsyncRepository, JsonFileStore, importCsv
  src/net/                ExchangeRatesClient (НБУ)
  src/cli/                buildParser, runCli, команди
  src/server/             buildRouter, buildHandler, requestLogger
  src/report/             buildReport
test/                     44 тести
tool/generate_big_csv.dart
data/sample_readings.csv  приклад вхідних даних (20 рядків, 5 пошкоджених)
docs/                     виводи analyze, test, pub deps, pub outdated
```

**Чому так.** У `bin/` лише запуск, бо код з `bin/` не можна імпортувати й
протестувати; вся логіка в `lib/src/`, яку інші пакети не повинні
імпортувати напряму, а публічний API задає фасад. Підкаталоги `src/`
відповідають шарам: модель не знає про файли й мережу, сховища — про CLI,
сервіс і CLI — тонкі адаптери над спільною моделлю та сховищами.
`runCli` приймає `out`, `err` і фабрику HTTP-клієнта, а `buildHandler` —
сховище й функцію журналу: так обидва шари тестуються без процесів, мережі
й консолі.

## Рішення й типи даних

* **`toJson`/`fromJson` вручну**, з явними приведеннями `as String`,
  `(json['previous'] as num).toDouble()`: результат `jsonDecode` має тип
  `Object?`/`dynamic`, і приведення одразу показує, яке поле не того типу.
  `num` замість `double`, бо `jsonDecode` повертає `int` для `5455` без
  дробової частини. Кодогенерація (`json_serializable`) у роботі заборонена.
* **`JsonFileStore`**: шлях будується `p.join(directory, fileName)`; файлу
  немає → порожній список; каталог створюється за потреби. Для невеликого
  JSON доречно `readAsString`, бо JSON однаково треба розібрати цілком.
* **`importCsv`** — `File.openRead()` → `utf8.decoder` → `LineSplitter`,
  `await for` по рядках: пам'ять не залежить від розміру файлу. Режим
  `--dry-run` перевіряє файл, нічого не накопичуючи.
* **Мережа**: `ExchangeRatesClient` отримує `http.Client` ззовні.
  Команди `rates` і `stats` створюють один клієнт для кількох запитів до
  `bank.gov.ua` і закривають його у `finally`. Відмови зводяться до
  `RatesException` з `FailureKind`: `network` (`SocketException`,
  `ClientException`, тайм-аут), `httpStatus` (код поза 2xx — успішний
  `await` ще не означає успішний запит), `badBody` (`FormatException` або
  `TypeError` під час розбору). `TypeError` перехоплюється лише на цій межі,
  щоб перетворити неочікувану структуру чужої відповіді на зрозумілу
  помилку; у власному коді помилки (`Error`) не перехоплюються.
* **API НБУ** обрано тому, що воно відкрите, не потребує ключа і дає дані,
  корисні для предметної області (вартість комунальних послуг у валюті).
  Секретів у репозиторії немає; `.gitignore` містить `.dart_tool/`,
  `build/`, `.env`.
* **Сервіс** працює поверх `AsyncRepository` з ЛР 3; `bin/server.dart`
  підписується на `repo.events` і зберігає файл після кожної зміни, а під
  час зупинки скасовує підписку. Розрізнення помилок: «немає сутності» —
  `404`, «запит некоректний» — `400`, «конфлікт з наявною» — `409`.
* **Middleware** `requestLogger` журналює метод, шлях, код і тривалість;
  у тестах замість `print` передається `logLines.add`.

## Залежності з pub.dev

| Пакет | Розділ | Навіщо | Альтернативи |
|---|---|---|---|
| `args` | dependencies | команди, опції, `allowed`, `mandatory`, довідка | ручний розбір `List<String>` (багато коду, немає довідки); `cli_completion`, `dcli` — надмірні |
| `http` | dependencies | HTTP-клієнт, `http.Client`, `MockClient` для тестів | `dart:io HttpClient` (низькорівневий, без простої підміни); `dio` — сторонній і важчий, інтерсептори тут не потрібні |
| `path` | dependencies | `p.join` для шляхів незалежно від ОС | конкатенація з `/` (ламається на Windows), `Platform.pathSeparator` вручну |
| `shelf` | dependencies | сервер, `Request`/`Response`, `Pipeline`, `Middleware` — вимога роботи | `dart:io HttpServer` (без конвеєра middleware), `dart_frog` — фреймворк поверх shelf |
| `shelf_router` | dependencies | маршрути з параметрами `/items/<id>` | ручний `switch` за `request.url` |
| `test` | dev_dependencies | модульні тести | `checks` — ще нестабільний |
| `lints` | dev_dependencies | правила аналізатора | `very_good_analysis` |

`test` належить до `dev_dependencies`, бо потрібен лише для розробки:
застосунок і сервіс його не імпортують, тож він не потрапляє ні у
скомпільований файл, ні в залежності тих, хто використовуватиме пакет.

`dart pub deps`: 5 прямих залежностей, 2 залежності розробки, 46
транзитивних пакетів (повне дерево — `docs/lab4_pub_deps_tree.txt`).
`dart pub outdated`: «Found no outdated packages» — усі обмеження вже
дозволяють останні версії, оновлювати нічого не потрібно.

`pubspec.lock` закомічено: це застосунок, і кожен має збирати його з тими
самими версіями залежностей.

## Оператор `!`, `late`, `dynamic`

* **`!`** — лише в `parseStrictDate` після `namedGroup` обов'язкових груп
  регулярного виразу (див. ЛР 1).
* **`late`** — лише в тестах для змінних, що ініціалізуються в `setUp`
  перед кожним тестом (`repo`, `handler`, `tempDir`, `out`, `err`): кожен
  тест отримує свіжий стан.
* **`dynamic`** — явно не використовується. `jsonDecode` повертає
  `dynamic`; його результат одразу перевіряється (`is! List<Object?>`,
  `is! Map<String, Object?>`) або приводиться (`as`), завдяки `strict-casts`
  неявних приведень немає.

## Вивід `dart analyze` і `dart test`

```text
Analyzing meter_readings...
No issues found!
```

```text
00:00 +44: All tests passed!
```

Повні виводи — у `docs/`.
