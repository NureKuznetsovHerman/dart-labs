/// Потокове читання великого CSV-файлу з показаннями.
library;

import 'dart:convert';
import 'dart:io';

import '../model/meter_reading.dart';

/// Префікс рядка-коментаря, який пропускається під час імпорту.
const commentPrefix = '#';

/// Результат обробки одного рядка файлу.
typedef ImportedLine = ({int lineNo, MeterReading? reading, String? error});

/// Читає CSV-файл [path] рядок за рядком, не завантажуючи його в пам'ять.
///
/// Файл читається через `openRead()` з конвеєром декодерів `utf8.decoder`
/// і [LineSplitter]. Порожні рядки й коментарі (`#`) пропускаються;
/// пошкоджений рядок не зупиняє імпорт, а повертається з описом помилки.
Stream<ImportedLine> importCsv(String path) async* {
  final lines = File(path)
      .openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  var lineNo = 0;
  await for (final line in lines) {
    lineNo++;
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith(commentPrefix)) continue;
    final (:reading, :error) = MeterReading.tryParse(trimmed);
    yield (lineNo: lineNo, reading: reading, error: error);
  }
}
