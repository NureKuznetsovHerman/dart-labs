/// Замикання: лічильник оброблених записів і фабрика предикатів.
library;

import 'reading.dart';

/// Створює лічильник викликів.
///
/// Повернена функція захоплює локальну змінну `count`, яка живе доти,
/// доки існує сама функція-лічильник. Кожен виклик збільшує `count` на 1
/// й повертає нове значення.
int Function() makeCounter() {
  var count = 0;
  return () => ++count;
}

/// Фабрика предикатів: «вартість показання перевищує [threshold] грн».
///
/// Повернений предикат захоплює параметр [threshold].
bool Function(Reading) costAbove(double threshold) =>
    (r) => costOf(r) > threshold;

/// Фабрика предикатів: «показання належить до місяця [month] року [year]».
bool Function(Reading) inMonth(int year, int month) =>
    (r) => r.date.year == year && r.date.month == month;
