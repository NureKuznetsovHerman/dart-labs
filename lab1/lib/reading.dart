/// Тип запису «показання лічильника» та довідкові константи предметної
/// області.
///
/// У лабораторній роботі 1 класи навмисно не використовуються, тому
/// сутність подано іменованим записом (record), а не класом.
library;

/// Одне показання лічильника.
///
/// * [id] — ідентифікатор запису;
/// * [date] — дата зняття показання;
/// * [service] — код типу послуги (див. [serviceUnits]);
/// * [meterNo] — заводський номер лічильника у форматі `XX-000000`;
/// * [previous], [current] — попереднє та поточне значення лічильника;
/// * [tariff] — тариф, грн за одиницю спожитого ресурсу.
typedef Reading = ({
  String id,
  DateTime date,
  String service,
  String meterNo,
  double previous,
  double current,
  double tariff,
});

/// Результат розбору рядка: або [reading], або опис помилки [error].
typedef ParseResult = ({Reading? reading, String? error});

/// Відомі типи послуг і одиниці виміру спожитого ресурсу.
const serviceUnits = <String, String>{
  'electricity': 'кВт·год',
  'cold_water': 'м³',
  'hot_water': 'м³',
  'gas': 'м³',
  'heating': 'Гкал',
};

/// Обсяг спожитого ресурсу за показанням [r].
double consumptionOf(Reading r) => r.current - r.previous;

/// Вартість спожитого ресурсу за показанням [r], грн.
double costOf(Reading r) => consumptionOf(r) * r.tariff;
