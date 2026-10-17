import 'dart:async';

import '../../domain/entities/country.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../datasources/local/favorites_data_source.dart';
import '../datasources/remote/user_firestore_data_source.dart';
import '../models/country_mapper.dart';

/// Избранное: Hive — основной источник (работает офлайн),
/// Firestore — копия в облаке для вошедшего пользователя.
class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl(this._local, {UserCloudStore? cloud, CurrentUserId? currentUserId})
      : _cloud = cloud,
        _currentUserId = currentUserId ?? (() => null);

  final FavoritesDataSource _local;
  final UserCloudStore? _cloud;
  final CurrentUserId _currentUserId;
  final _changes = StreamController<List<Country>>.broadcast();

  @override
  List<Country> getFavorites() {
    final list = _local.readAll().map(CountryMapper.fromMap).toList()
      ..sort((a, b) => a.nameEn.compareTo(b.nameEn));
    return list;
  }

  @override
  bool isFavorite(String code) => _local.contains(code);

  @override
  Future<bool> toggle(Country country) async {
    final nowFavorite = !_local.contains(country.code);
    final map = CountryMapper.toMap(country);
    if (nowFavorite) {
      await _local.put(country.code, map);
    } else {
      await _local.remove(country.code);
    }
    _notify();

    // В облако пишем без await: без сети Firestore поставит запись в очередь
    // и отправит позже, а интерфейс ждать не должен.
    final uid = _currentUserId();
    final cloud = _cloud;
    if (uid != null && cloud != null) {
      unawaited(
        (nowFavorite ? cloud.putFavorite(uid, country.code, map) : cloud.removeFavorite(uid, country.code))
            .catchError((Object _) {}),
      );
    }
    return nowFavorite;
  }

  /// После входа: объединяем избранное с облаком (ничего не теряется
  /// ни на телефоне, ни в Firestore).
  Future<void> syncWithCloud(String uid) async {
    final cloud = _cloud;
    if (cloud == null) return;
    final remote = await cloud.fetchFavorites(uid);
    final remoteCodes = <String>{};
    for (final map in remote) {
      final code = map['code'] as String?;
      if (code == null) continue;
      remoteCodes.add(code);
      if (!_local.contains(code)) await _local.put(code, map);
    }
    for (final map in _local.readAll()) {
      final code = map['code'] as String;
      if (!remoteCodes.contains(code)) {
        unawaited(cloud.putFavorite(uid, code, map).catchError((Object _) {}));
      }
    }
    _notify();
  }

  /// При выходе избранное прошлого пользователя убираем с устройства.
  Future<void> clearLocal() async {
    for (final map in _local.readAll()) {
      await _local.remove(map['code'] as String);
    }
    _notify();
  }

  void _notify() => _changes.add(getFavorites());

  /// Каждый подписчик сразу получает текущий список, затем — все изменения.
  @override
  Stream<List<Country>> watch() => Stream.multi((controller) {
        controller.add(getFavorites());
        final sub = _changes.stream.listen(controller.add, onError: controller.addError);
        controller.onCancel = sub.cancel;
      });
}
