import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/country.dart';
import '../../domain/repositories/country_repository.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../../domain/repositories/quiz_repository.dart';

enum HomeStatus { loading, ready, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.loading,
    this.countryOfTheDay,
    this.totalCountries = 0,
    this.favoritesCount = 0,
    this.bestPercent,
    this.fromCache = false,
    this.error,
  });

  final HomeStatus status;
  final Country? countryOfTheDay;
  final int totalCountries;
  final int favoritesCount;
  final int? bestPercent;
  final bool fromCache;
  final String? error;

  HomeState withFavoritesCount(int count) => HomeState(
        status: status,
        countryOfTheDay: countryOfTheDay,
        totalCountries: totalCountries,
        favoritesCount: count,
        bestPercent: bestPercent,
        fromCache: fromCache,
        error: error,
      );

  @override
  List<Object?> get props =>
      [status, countryOfTheDay, totalCountries, favoritesCount, bestPercent, fromCache, error];
}

/// Главная: «страна дня» и статистика пользователя.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required CountryRepository countries,
    required FavoritesRepository favorites,
    required QuizRepository quiz,
    DateTime Function()? clock,
  })  : _countries = countries,
        _favorites = favorites,
        _quiz = quiz,
        _clock = clock ?? DateTime.now,
        super(const HomeState()) {
    // Счётчик избранного обновляется сразу, даже если главная уже открыта.
    _favoritesSub = _favorites.watch().listen(
      (list) => emit(state.withFavoritesCount(list.length)),
    );
  }

  final CountryRepository _countries;
  final FavoritesRepository _favorites;
  final QuizRepository _quiz;
  final DateTime Function() _clock;
  StreamSubscription<List<Country>>? _favoritesSub;

  @override
  Future<void> close() async {
    await _favoritesSub?.cancel();
    return super.close();
  }

  Future<void> load({bool forceRefresh = false}) async {
    // При pull-to-refresh старые данные остаются на экране.
    if (state.status != HomeStatus.ready) emit(const HomeState());
    try {
      final result = await _countries.getAllCountries(forceRefresh: forceRefresh);
      emit(HomeState(
        status: HomeStatus.ready,
        countryOfTheDay: pickCountryOfTheDay(result.countries, _clock()),
        totalCountries: result.countries.length,
        favoritesCount: _favorites.getFavorites().length,
        bestPercent: _quiz.bestPercent(),
        fromCache: result.fromCache,
      ));
    } on Failure catch (e) {
      emit(HomeState(
        status: HomeStatus.failure,
        favoritesCount: _favorites.getFavorites().length,
        bestPercent: _quiz.bestPercent(),
        error: e.message,
      ));
    }
  }

  /// Страна дня одинакова в течение суток: индекс зависит только от даты.
  static Country? pickCountryOfTheDay(List<Country> countries, DateTime now) {
    final withCapital = countries.where((c) => c.hasCapital && c.population > 0).toList()
      ..sort((a, b) => a.code.compareTo(b.code));
    if (withCapital.isEmpty) return null;
    final dayNumber = DateTime.utc(now.year, now.month, now.day)
            .difference(DateTime.utc(2024))
            .inDays;
    // Умножение на простое число «перемешивает» порядок, чтобы страны
    // не шли подряд по алфавиту.
    return withCapital[(dayNumber * 7919) % withCapital.length];
  }
}
