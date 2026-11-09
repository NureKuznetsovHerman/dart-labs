/// Маскування номерів лічильників і арифметика дат.
library;

import 'reading.dart';
import 'validation.dart';

/// Кількість останніх цифр номера, які лишаються видимими після маскування.
const visibleDigits = 2;

/// Символ, яким замінюються приховані цифри.
const maskChar = '*';

/// Маскує заводський номер лічильника: `EL-104233` → `EL-****33`.
///
/// Використовує іменовані групи шаблону [meterNoPattern]; рядок, що не
/// відповідає формату, повертається без змін.
String maskMeterNo(String meterNo) =>
    meterNo.replaceAllMapped(meterNoPattern, (m) {
      final match = m as RegExpMatch;
      final prefix = match.namedGroup('prefix');
      final serial = match.namedGroup('serial') ?? '';
      final hidden = serial.length - visibleDigits;
      return '$prefix-${maskChar * hidden}${serial.substring(hidden)}';
    });

/// Вік показання [r] у днях відносно дати [now] (за замовчуванням — зараз).
int ageInDays(Reading r, {DateTime? now}) =>
    (now ?? DateTime.now()).difference(r.date).inDays;

/// Тривалість розрахункового періоду між двома показаннями.
Duration periodBetween(Reading earlier, Reading later) =>
    later.date.difference(earlier.date);

/// Середньодобове споживання між показаннями [r] за період [period].
double dailyConsumption(Reading r, Duration period) =>
    period.inDays == 0 ? 0 : consumptionOf(r) / period.inDays;
