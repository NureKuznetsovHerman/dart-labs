/// Методи розширення вбудованих типів для предметної області.
library;

import 'meter_reading.dart';
import 'service_type.dart';

/// Кількість символів у даті формату `РРРР-ММ-ДД`.
const _isoDateLength = 10;

/// Кількість символів у періоді формату `РРРР-ММ`.
const _periodLength = 7;

/// Форматування дат, потрібне для звітів за показаннями.
extension DateFormatting on DateTime {
  /// Дата у форматі `РРРР-ММ-ДД` без часу.
  String get isoDate => toIso8601String().substring(0, _isoDateLength);

  /// Розрахунковий період у форматі `РРРР-ММ`.
  String get billingPeriod => toIso8601String().substring(0, _periodLength);
}

/// Агрегування колекцій показань.
extension ReadingAggregates on Iterable<MeterReading> {
  /// Загальна вартість, грн.
  double get totalCost => map((r) => r.cost).fold(0.0, (a, b) => a + b);

  /// Показання лише для послуги [service].
  Iterable<MeterReading> forService(ServiceType service) =>
      where((r) => r.service == service);

  /// Групування за типом послуги.
  Map<ServiceType, List<MeterReading>> groupByService() =>
      fold({}, (groups, r) {
        (groups[r.service] ??= []).add(r);
        return groups;
      });

  /// Мінімальна, максимальна та середня вартість; нулі для порожньої
  /// колекції.
  ({double min, double max, double average}) costRange() {
    if (isEmpty) return (min: 0, max: 0, average: 0);
    final costs = map((r) => r.cost);
    return (
      min: costs.reduce((a, b) => a < b ? a : b),
      max: costs.reduce((a, b) => a > b ? a : b),
      average: totalCost / length,
    );
  }
}
