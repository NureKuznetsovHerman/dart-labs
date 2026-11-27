/// Оцінювання показань зіставленням зі зразком.
library;

import 'meter_reading.dart';
import 'service_type.dart';

/// Місячна норма споживання електроенергії, кВт·год.
const electricityNorm = 250.0;

/// Місячна норма споживання води, м³.
const waterNorm = 6.0;

/// Поріг «великого» рахунку, грн.
const highCost = 2000.0;

/// Оцінює показання [r], використовуючи патерни об'єктів з охоронцями.
String assess(MeterReading r) => switch (r) {
  MeterReading(consumption: 0.0) => 'нульове споживання: перевірте лічильник',
  MeterReading(service: ServiceType.electricity, :final consumption)
      when consumption > electricityNorm =>
    'перевищено норму $electricityNorm кВт·год',
  MeterReading(
    service: ServiceType.coldWater || ServiceType.hotWater,
    :final consumption,
  )
      when consumption > waterNorm =>
    'перевищено норму води $waterNorm м³',
  MeterReading(:final cost) when cost > highCost => 'великий рахунок',
  _ => 'у межах норми',
};
