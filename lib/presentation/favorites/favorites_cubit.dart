import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/country.dart';
import '../../domain/repositories/favorites_repository.dart';

/// Список избранного. Подписан на поток репозитория, поэтому
/// обновляется сам, когда страну добавляют из карточки.
class FavoritesCubit extends Cubit<List<Country>> {
  FavoritesCubit(this._repository) : super(const []) {
    _subscription = _repository.watch().listen(emit);
  }

  final FavoritesRepository _repository;
  late final StreamSubscription<List<Country>> _subscription;

  Future<void> toggle(Country country) async {
    // Удаление показываем сразу (оптимистично) — это нужно Dismissible:
    // смахнутый элемент должен исчезнуть из списка в том же кадре.
    if (state.any((c) => c.code == country.code)) {
      emit(state.where((c) => c.code != country.code).toList());
    }
    await _repository.toggle(country);
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
