/// Форматування текстового звіту за показаннями.
library;

import 'grouping.dart';
import 'pipelines.dart';
import 'reading.dart';

/// Кількість знаків після коми для грошових сум.
const moneyDigits = 2;

/// Формує текстовий звіт за списком [items].
///
/// * [topCount] — скільки найдорожчих показань показати;
/// * [ascending] — напрям сортування за вартістю;
/// * [separator] — роздільник колонок;
/// * [title] — заголовок звіту.
String buildReport(
  List<Reading> items, {
  int topCount = 5,
  bool ascending = false,
  String separator = ' | ',
  String title = 'Звіт за показаннями лічильників',
}) {
  final buffer = StringBuffer()
    ..writeln(title)
    ..writeln('=' * title.length);

  final top = sortedBy(items, byCost, ascending: ascending).take(topCount);
  buffer.writeln(ascending ? 'Найдешевші $topCount:' : 'Найдорожчі $topCount:');
  for (final r in top) {
    buffer.writeln(
      [
        r.id,
        r.date.toIso8601String().substring(0, 10),
        r.service.padRight(11),
        '${consumptionOf(r).toStringAsFixed(3).padLeft(9)} '
            '${serviceUnits[r.service]}',
        '${costOf(r).toStringAsFixed(moneyDigits).padLeft(9)} грн',
      ].join(separator),
    );
  }

  buffer.writeln('\nВартість за послугами:');
  final perService = costPerGroup(groupByService(items));
  for (final MapEntry(:key, :value) in perService.entries) {
    buffer.writeln(
      '${key.padRight(11)}$separator'
      '${value.toStringAsFixed(moneyDigits).padLeft(10)} грн',
    );
  }
  buffer.writeln(
    '\nРазом: ${totalCost(items).toStringAsFixed(moneyDigits)} грн',
  );
  return buffer.toString();
}
