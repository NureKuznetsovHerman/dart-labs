/// Перевірка діапазонів значень показань.
library;

import 'reading.dart';

/// Найменший допустимий рік показання.
const minYear = 2000;

/// Найбільший допустимий тариф, грн за одиницю.
const maxTariff = 5000.0;

/// Шаблон заводського номера лічильника: дві літери, дефіс, шість цифр.
final meterNoPattern = RegExp(r'^(?<prefix>[A-Z]{2})-(?<serial>\d{6})$');

/// Перевіряє показання [r] і повертає перелік порушень.
///
/// Порожній список означає, що показання коректне. Дата [now] потрібна,
/// щоб відхилити показання «з майбутнього»; якщо її не передано,
/// використовується поточний момент.
List<String> validate(Reading r, {DateTime? now}) {
  final today = now ?? DateTime.now();
  return [
    if (!serviceUnits.containsKey(r.service))
      'невідомий тип послуги «${r.service}»',
    if (r.date.year < minYear) 'рік ${r.date.year} менший за $minYear',
    if (r.date.isAfter(today)) 'дата показання в майбутньому',
    if (!meterNoPattern.hasMatch(r.meterNo))
      'номер лічильника «${r.meterNo}» не відповідає формату XX-000000',
    if (r.previous < 0) 'попереднє значення від’ємне',
    if (r.current < r.previous)
      'поточне значення ${r.current} менше за попереднє ${r.previous}',
    if (r.tariff <= 0 || r.tariff > maxTariff)
      'тариф ${r.tariff} поза діапазоном (0; $maxTariff]',
  ];
}

/// Чи коректне показання [r] (без жодного порушення).
bool isValid(Reading r, {DateTime? now}) => validate(r, now: now).isEmpty;
