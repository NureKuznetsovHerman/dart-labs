/// Текстовий звіт за показаннями.
library;

import '../model/extensions.dart';
import '../model/meter_reading.dart';

/// Кількість знаків після коми для грошових сум.
const moneyDigits = 2;

/// Формує текстовий звіт за списком [items].
///
/// * [topCount] — скільки найдорожчих показань показати;
/// * [ascending] — напрям сортування за вартістю;
/// * [separator] — роздільник колонок.
String buildReport(
  List<MeterReading> items, {
  int topCount = 5,
  bool ascending = false,
  String separator = ' | ',
}) {
  const title = 'Звіт за показаннями лічильників';
  final buffer = StringBuffer()
    ..writeln(title)
    ..writeln('=' * title.length);
  final sorted = [...items]
    ..sort(
      (a, b) => ascending ? a.cost.compareTo(b.cost) : b.cost.compareTo(a.cost),
    );
  for (final r in sorted.take(topCount)) {
    buffer.writeln(
      [
        r.id,
        r.date.isoDate,
        r.service.label.padRight(14),
        r.service.format(r.consumption, digits: 3).padLeft(14),
        '${r.cost.toStringAsFixed(moneyDigits).padLeft(9)} грн',
      ].join(separator),
    );
  }
  buffer.writeln('\nВартість за послугами:');
  for (final MapEntry(key: service, value: group)
      in items.groupByService().entries) {
    buffer.writeln(
      '${service.label.padRight(14)}$separator'
      '${group.totalCost.toStringAsFixed(moneyDigits).padLeft(10)} грн',
    );
  }
  buffer.writeln(
    '\nРазом: ${items.totalCost.toStringAsFixed(moneyDigits)} грн',
  );
  return buffer.toString();
}
