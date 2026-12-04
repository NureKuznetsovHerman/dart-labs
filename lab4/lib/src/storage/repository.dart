/// Узагальнене сховище сутностей.
library;

import '../model/identifiable.dart';

/// Сховище сутностей, які вміють повідомляти власний ідентифікатор.
///
/// Обмеження `T extends Identifiable` гарантує, що в кожного елемента є
/// [Identifiable.id], тож сховище може індексувати елементи без приведень
/// типів, а покласти в нього `int` чи `String` не дасть компілятор.
class Repository<T extends Identifiable> {
  final Map<String, T> _items = {};

  /// Додає [item]; елемент з тим самим ідентифікатором замінюється.
  void add(T item) => _items[item.id] = item;

  /// Додає всі елементи [items].
  void addAll(Iterable<T> items) => items.forEach(add);

  /// Повертає елемент з ідентифікатором [id] або `null`.
  T? findById(String id) => _items[id];

  /// Видаляє елемент з ідентифікатором [id]; повертає видалений елемент.
  T? remove(String id) => _items.remove(id);

  /// Елементи, що задовольняють [test].
  Iterable<T> where(bool Function(T) test) => _items.values.where(test);

  /// Усі елементи в порядку додавання.
  Iterable<T> get all => _items.values;

  /// Кількість елементів.
  int get length => _items.length;
}
