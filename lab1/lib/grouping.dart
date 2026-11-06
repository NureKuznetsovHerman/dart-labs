/// Групування та сортування показань.
library;

import 'pipelines.dart';
import 'reading.dart';

/// Критерій сортування показань.
typedef SortKey = Comparable<Object> Function(Reading r);

/// Сортування за датою показання.
Comparable<Object> byDate(Reading r) => r.date;

/// Сортування за вартістю спожитого ресурсу.
Comparable<Object> byCost(Reading r) => costOf(r);

/// Групує показання за типом послуги.
Map<String, List<Reading>> groupByService(Iterable<Reading> readings) =>
    readings.fold(<String, List<Reading>>{}, (groups, r) {
      (groups[r.service] ??= []).add(r);
      return groups;
    });

/// Обчислює загальну вартість для кожної групи [groups].
Map<String, double> costPerGroup(Map<String, List<Reading>> groups) => {
  for (final MapEntry(:key, :value) in groups.entries) key: totalCost(value),
};

/// Повертає новий список показань, відсортований за [key].
///
/// Напрям задається іменованим параметром [ascending]; вихідна колекція
/// не змінюється. Для однакових ключів порядок визначає ідентифікатор,
/// щоб результат був стабільним.
List<Reading> sortedBy(
  Iterable<Reading> readings,
  SortKey key, {
  bool ascending = true,
}) {
  final direction = ascending ? 1 : -1;
  return readings.toList()..sort((a, b) {
    final primary = key(a).compareTo(key(b));
    return direction * (primary != 0 ? primary : a.id.compareTo(b.id));
  });
}
