/// Збереження показань у файлі формату JSON.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../model/meter_reading.dart';

/// Типове ім'я файлу з даними.
const defaultDataFileName = 'readings.json';

/// Відступ у збереженому JSON для зручного читання людиною.
const _jsonIndent = '  ';

/// Файлове сховище показань: один JSON-масив у файлі [path].
class JsonFileStore {
  /// Створює сховище у каталозі [directory] з файлом [fileName].
  JsonFileStore(String directory, {String fileName = defaultDataFileName})
    : path = p.join(directory, fileName);

  /// Повний шлях до файлу з даними (побудовано через `p.join`).
  final String path;

  /// Завантажує показання; якщо файлу ще немає, повертає порожній список.
  ///
  /// Кидає [FormatException], якщо вміст файлу не є JSON-масивом об'єктів.
  Future<List<MeterReading>> load() async {
    final file = File(path);
    if (!await file.exists()) return [];
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! List<Object?>) {
      throw FormatException('очікувався JSON-масив', path);
    }
    return [
      for (final item in decoded)
        MeterReading.fromJson(item as Map<String, Object?>),
    ];
  }

  /// Зберігає [readings], створюючи каталог за потреби.
  Future<void> save(Iterable<MeterReading> readings) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    const encoder = JsonEncoder.withIndent(_jsonIndent);
    await file.writeAsString(
      encoder.convert([for (final r in readings) r.toJson()]),
      flush: true,
    );
  }
}
