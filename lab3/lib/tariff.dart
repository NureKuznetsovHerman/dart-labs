/// Запечатана ієрархія тарифних планів.
library;

/// Відсотків у цілому.
const percentBase = 100.0;

/// Тарифний план: правило перетворення обсягу спожитого ресурсу на вартість.
///
/// Клас запечатаний (`sealed`): усі підтипи оголошено в цьому файлі, тому
/// `switch` за тарифом перевіряється компілятором на вичерпність.
sealed class Tariff {
  /// Конструктор для підтипів.
  const Tariff();

  /// Повертає вартість спожитого обсягу [consumption], грн.
  double costFor(double consumption);
}

/// Одноставковий тариф: однакова ціна за кожну одиницю.
class const FlatTariff(
  /// Ціна за одиницю, грн.
  final double rate,
) extends Tariff {
  /// Створює тариф із заданими параметрами.
  this;

  @override
  double costFor(double consumption) => consumption * rate;
}

/// Двоступеневий тариф: до [limit] одиниць — за [baseRate], понад — за
/// [excessRate].
class const TieredTariff(
  /// Межа першого ступеня, одиниць.
  final double limit,

  /// Ціна в межах [limit], грн.
  final double baseRate,

  /// Ціна понад [limit], грн.
  final double excessRate,
) extends Tariff {
  /// Створює тариф із заданими параметрами.
  this;

  @override
  double costFor(double consumption) => consumption <= limit
      ? consumption * baseRate
      : limit * baseRate + (consumption - limit) * excessRate;
}

/// Пільговий тариф: базова ціна зі знижкою [discountPercent] відсотків.
class const SubsidizedTariff(
  /// Ціна за одиницю без пільги, грн.
  final double rate,

  /// Розмір пільги, відсотків.
  final double discountPercent,
) extends Tariff {
  /// Створює тариф із заданими параметрами.
  this;

  @override
  double costFor(double consumption) =>
      consumption * rate * (1 - discountPercent / percentBase);
}

/// Тариф з абонентською платою [fee] за період і ціною [rate] за одиницю.
class const FixedFeeTariff(
  /// Абонентська плата за розрахунковий період, грн.
  final double fee,

  /// Ціна за одиницю, грн.
  final double rate,
) extends Tariff {
  /// Створює тариф із заданими параметрами.
  this;

  @override
  double costFor(double consumption) => fee + consumption * rate;
}

/// Короткий опис тарифу [tariff] для звіту.
///
/// `switch`-вираз не має гілки `default`: компілятор сам перевіряє, що
/// враховано всі підтипи [Tariff].
String describeTariff(Tariff tariff) => switch (tariff) {
  FlatTariff(:final rate) => 'одноставковий, $rate грн',
  TieredTariff(:final limit, :final baseRate, :final excessRate) =>
    'двоступеневий: до $limit — $baseRate грн, понад — $excessRate грн',
  SubsidizedTariff(:final rate, :final discountPercent) =>
    'пільговий: $rate грн зі знижкою $discountPercent%',
  FixedFeeTariff(:final fee, :final rate) =>
    'з абонплатою $fee грн і ціною $rate грн',
};
