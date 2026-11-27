/// Базові абстракції сутностей предметної області.
library;

/// Сутність, яка вміє повідомляти власний ідентифікатор.
abstract interface class Identifiable {
  /// Унікальний ідентифікатор сутності.
  String get id;
}

/// Базовий клас сутностей проєкту з незмінним ідентифікатором.
abstract class Entity implements Identifiable {
  /// Створює сутність з ідентифікатором [id].
  const Entity(this.id);

  @override
  final String id;
}
