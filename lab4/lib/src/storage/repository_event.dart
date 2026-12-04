/// Події зміни вмісту асинхронного сховища.
library;

import '../model/identifiable.dart';

/// Подія сховища, що стосується елемента з ідентифікатором [id].
///
/// Ієрархія запечатана: споживач може обробити події вичерпним `switch`.
sealed class RepositoryEvent<T extends Identifiable> {
  /// Конструктор для підтипів.
  const RepositoryEvent(this.id);

  /// Ідентифікатор елемента, якого стосується подія.
  final String id;
}

/// Новий елемент [item] додано до сховища.
final class ItemAdded<T extends Identifiable> extends RepositoryEvent<T> {
  /// Створює подію додавання.
  ItemAdded(this.item) : super(item.id);

  /// Доданий елемент.
  final T item;

  @override
  String toString() => 'додано $id';
}

/// Наявний елемент замінено на [item].
final class ItemUpdated<T extends Identifiable> extends RepositoryEvent<T> {
  /// Створює подію оновлення.
  ItemUpdated(this.item) : super(item.id);

  /// Нова версія елемента.
  final T item;

  @override
  String toString() => 'оновлено $id';
}

/// Елемент з ідентифікатором [id] видалено.
final class ItemRemoved<T extends Identifiable> extends RepositoryEvent<T> {
  /// Створює подію видалення.
  const ItemRemoved(super.id);

  @override
  String toString() => 'видалено $id';
}
