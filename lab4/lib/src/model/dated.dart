/// Домішка для сутностей, прив'язаних до дати.
library;

import 'extensions.dart';
import 'identifiable.dart';

/// Поведінка «сутність має дату»: вік, розрахунковий період, мітка.
///
/// Обмеження `on Entity` дозволяє підмішувати домішку лише до сутностей
/// і водночас відкриває всередині неї доступ до [Entity.id].
mixin Dated on Entity {
  /// Дата, до якої прив'язано сутність.
  DateTime get recordedAt;

  /// Вік сутності в днях відносно [now] (за замовчуванням — зараз).
  int ageInDays({DateTime? now}) =>
      (now ?? DateTime.now()).difference(recordedAt).inDays;

  /// Розрахунковий період у форматі `РРРР-ММ`.
  String get billingPeriod => recordedAt.billingPeriod;

  /// Чи потрапляє дата сутності в проміжок [from]–[to] включно.
  bool isWithin(DateTime from, DateTime to) =>
      !recordedAt.isBefore(from) && !recordedAt.isAfter(to);

  /// Коротка мітка для журналів: ідентифікатор і дата.
  String get stamp => '$id від ${recordedAt.isoDate}';
}
