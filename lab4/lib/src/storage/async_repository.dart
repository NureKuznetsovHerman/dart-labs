/// Асинхронне сховище сутностей з імітацією затримки джерела даних.
library;

import 'dart:async';

import '../model/identifiable.dart';
import 'repository_event.dart';

/// Типова затримка однієї операції «джерела даних».
const defaultLatency = Duration(milliseconds: 300);

/// Типовий інтервал між елементами в [AsyncRepository.watchAll].
const defaultStreamInterval = Duration(milliseconds: 100);

/// Виняток: елемента з ідентифікатором [id] немає у сховищі.
class ItemNotFoundException implements Exception {
  /// Створює виняток для ідентифікатора [id].
  const ItemNotFoundException(this.id);

  /// Ідентифікатор, якого не знайдено.
  final String id;

  @override
  String toString() => 'ItemNotFoundException: немає елемента «$id»';
}

/// Асинхронне сховище сутностей предметної області.
///
/// Кожна операція повертає [Future] і виконується із затримкою [latency],
/// яка імітує звернення до файлу чи мережі. Зміни публікуються в потік
/// [events].
class AsyncRepository<T extends Identifiable> {
  /// Створює сховище із затримками [latency] і [streamInterval].
  ///
  /// У тестах зручно передавати [Duration.zero].
  AsyncRepository({
    this.latency = defaultLatency,
    this.streamInterval = defaultStreamInterval,
  });

  /// Затримка однієї операції.
  final Duration latency;

  /// Інтервал між елементами в [watchAll].
  final Duration streamInterval;

  final Map<String, T> _items = {};

  // Потік одноразової підписки: події, додані до появи слухача,
  // буферизуються контролером і не губляться.
  final StreamController<RepositoryEvent<T>> _events = StreamController();

  /// Потік подій зміни вмісту (одноразова підписка).
  Stream<RepositoryEvent<T>> get events => _events.stream;

  /// Кількість елементів зараз, без очікування (для діагностики).
  int get length => _items.length;

  /// Повертає елемент за ідентифікатором [id] або `null`.
  Future<T?> load(String id) async {
    await Future<void>.delayed(latency);
    return _items[id];
  }

  /// Повертає всі елементи.
  Future<List<T>> loadAll() async {
    await Future<void>.delayed(latency);
    return List.unmodifiable(_items.values);
  }

  /// Зберігає [item]: додає новий або замінює наявний з тим самим `id`.
  Future<void> save(T item) async {
    await Future<void>.delayed(latency);
    final existed = _items.containsKey(item.id);
    _items[item.id] = item;
    _events.add(existed ? ItemUpdated(item) : ItemAdded(item));
  }

  /// Видаляє елемент з ідентифікатором [id].
  ///
  /// Завершується помилкою [ItemNotFoundException], якщо елемента немає.
  Future<void> delete(String id) async {
    await Future<void>.delayed(latency);
    if (_items.remove(id) == null) throw ItemNotFoundException(id);
    _events.add(ItemRemoved(id));
  }

  /// Видає елементи по одному в міру «надходження».
  ///
  /// Генератор лінивий: тіло не виконується, доки на потік не підписались.
  Stream<T> watchAll() async* {
    for (final item in List.of(_items.values)) {
      await Future<void>.delayed(streamInterval);
      yield item;
    }
  }

  /// Закриває потік подій; після цього сховище не можна змінювати.
  ///
  /// Майбутнє від [StreamController.close] потоку одноразової підписки
  /// завершується лише тоді, коли подію `done` отримає слухач. Якщо слухача
  /// немає, очікування зависло б назавжди, тому результат свідомо не
  /// очікується (`unawaited`).
  void close() => unawaited(_events.close());
}
