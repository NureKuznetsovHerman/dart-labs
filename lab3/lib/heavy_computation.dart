/// Важке синхронне обчислення та його винесення в ізолят.
library;

import 'dart:isolate';

/// Кількість синтетичних показань для «важкої» агрегації.
const syntheticReadingsCount = 60000000;

/// Параметри лінійного конгруентного генератора (як у glibc).
const _lcgMultiplier = 1103515245;
const _lcgIncrement = 12345;
const _lcgModulus = 1 << 31;

/// Середній тариф, грн за кВт·год, для синтетичних показань.
const _syntheticTariff = 4.32;

/// Найбільше синтетичне місячне споживання, кВт·год.
const _maxConsumption = 600;

/// Глобальна змінна для експерименту зі зміною стану в ізоляті.
var isolateExperimentCounter = 0;

/// Підсумок агрегації синтетичних показань.
typedef SyntheticSummary = ({int count, double totalCost, int maxConsumption});

/// Генерує [count] псевдовипадкових місячних споживань і агрегує їх.
///
/// Обчислення суто синхронне й навмисно важке: воно займає потік
/// виконання на сотні мілісекунд. Генератор детермінований ([seed]),
/// тому результат у головному ізоляті й у фоновому однаковий.
SyntheticSummary aggregateSynthetic(int count, {int seed = 42}) {
  var state = seed;
  var total = 0.0;
  var max = 0;
  for (var i = 0; i < count; i++) {
    state = (_lcgMultiplier * state + _lcgIncrement) % _lcgModulus;
    final consumption = state % _maxConsumption;
    total += consumption * _syntheticTariff;
    if (consumption > max) max = consumption;
  }
  return (count: count, totalCost: total, maxConsumption: max);
}

/// Виконує [aggregateSynthetic] в окремому ізоляті.
Future<SyntheticSummary> aggregateInIsolate(int count, {int seed = 42}) =>
    Isolate.run(() => aggregateSynthetic(count, seed: seed));

/// Змінює глобальну змінну всередині ізоляту й повертає значення, яке
/// ізолят бачив після зміни.
Future<int> mutateGlobalInIsolate() => Isolate.run(() {
  isolateExperimentCounter = 42;
  return isolateExperimentCounter;
});
