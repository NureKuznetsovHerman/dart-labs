/// Перелічення типів комунальних послуг.
library;

/// Тип комунальної послуги з одиницею виміру та граничним тарифом.
enum ServiceType {
  /// Електрична енергія.
  electricity('electricity', 'Електроенергія', 'кВт·год', 20),

  /// Холодне водопостачання.
  coldWater('cold_water', 'Холодна вода', 'м³', 200),

  /// Гаряче водопостачання.
  hotWater('hot_water', 'Гаряча вода', 'м³', 500),

  /// Природний газ.
  gas('gas', 'Газ', 'м³', 50),

  /// Централізоване опалення.
  heating('heating', 'Опалення', 'Гкал', 5000);

  /// Створює тип послуги.
  const ServiceType(this.code, this.label, this.unit, this.maxTariff);

  /// Код послуги у вхідних даних (CSV).
  final String code;

  /// Назва послуги українською.
  final String label;

  /// Одиниця виміру спожитого ресурсу.
  final String unit;

  /// Найбільший правдоподібний тариф, грн за одиницю.
  final double maxTariff;

  /// Чи є тариф [value] допустимим для цієї послуги.
  bool acceptsTariff(double value) => value > 0 && value <= maxTariff;

  /// Форматує кількість [amount] з одиницею виміру.
  String format(double amount, {int digits = 2}) =>
      '${amount.toStringAsFixed(digits)} $unit';

  /// Знаходить тип послуги за кодом [code] або повертає `null`.
  static ServiceType? fromCode(String code) =>
      values.where((s) => s.code == code).firstOrNull;
}
