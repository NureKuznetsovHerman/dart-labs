/// Конвеєри обробки колекцій показань: фільтрація, перетворення, згортання.
library;

import 'reading.dart';

/// Статистика за набором показань.
typedef CostStats = ({double total, double average, double min, double max});

/// Фільтрація: показання лише для послуги [service].
Iterable<Reading> byService(Iterable<Reading> readings, String service) =>
    readings.where((r) => r.service == service);

/// Перетворення: короткий рядок «дата: спожито одиниць».
Iterable<String> toConsumptionLines(Iterable<Reading> readings) => readings.map(
  (r) =>
      '${r.date.toIso8601String().substring(0, 10)}: '
      '${consumptionOf(r).toStringAsFixed(2)} ${serviceUnits[r.service]}',
);

/// Згортання: загальна вартість усіх показань, грн.
double totalCost(Iterable<Reading> readings) =>
    readings.map(costOf).fold(0.0, (sum, cost) => sum + cost);

/// Згортання: сумарне споживання за послугою [service].
double totalConsumption(Iterable<Reading> readings, String service) =>
    byService(
      readings,
      service,
    ).map(consumptionOf).fold(0.0, (sum, value) => sum + value);

/// Згортання до статистики вартості: сума, середнє, мінімум і максимум.
///
/// Для порожньої колекції повертає нулі — саме тому використано `fold`
/// з початковим значенням, а не `reduce`, який кидає [StateError].
CostStats costStats(Iterable<Reading> readings) {
  final costs = readings.map(costOf).toList();
  if (costs.isEmpty) return (total: 0, average: 0, min: 0, max: 0);
  final (:total, :min, :max) = costs.fold(
    (total: 0.0, min: double.infinity, max: double.negativeInfinity),
    (acc, c) => (
      total: acc.total + c,
      min: c < acc.min ? c : acc.min,
      max: c > acc.max ? c : acc.max,
    ),
  );
  return (total: total, average: total / costs.length, min: min, max: max);
}
