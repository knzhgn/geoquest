import '../entities/country.dart';

/// Избранные страны пользователя (хранятся локально, работают без сети).
abstract interface class FavoritesRepository {
  List<Country> getFavorites();

  bool isFavorite(String code);

  /// Добавляет или убирает страну. Возвращает новое значение «в избранном».
  Future<bool> toggle(Country country);

  /// Поток списка избранного — экраны обновляются сами при любом изменении.
  Stream<List<Country>> watch();
}
