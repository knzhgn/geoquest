import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/country.dart';
import '../../domain/repositories/country_repository.dart';
import '../../domain/repositories/favorites_repository.dart';

sealed class CountryDetailState extends Equatable {
  const CountryDetailState();

  @override
  List<Object?> get props => [];
}

class CountryDetailLoading extends CountryDetailState {
  const CountryDetailLoading();
}

class CountryDetailLoaded extends CountryDetailState {
  const CountryDetailLoaded({
    required this.country,
    required this.neighbours,
    required this.isFavorite,
  });

  final Country country;
  final List<Country> neighbours;
  final bool isFavorite;

  CountryDetailLoaded copyWith({bool? isFavorite}) => CountryDetailLoaded(
        country: country,
        neighbours: neighbours,
        isFavorite: isFavorite ?? this.isFavorite,
      );

  @override
  List<Object?> get props => [country, neighbours, isFavorite];
}

class CountryDetailError extends CountryDetailState {
  const CountryDetailError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Карточка страны: подробные данные, соседи и кнопка «в избранное».
class CountryDetailCubit extends Cubit<CountryDetailState> {
  CountryDetailCubit({
    required CountryRepository countries,
    required FavoritesRepository favorites,
  })  : _countries = countries,
        _favorites = favorites,
        super(const CountryDetailLoading());

  final CountryRepository _countries;
  final FavoritesRepository _favorites;

  Future<void> load(String code) async {
    emit(const CountryDetailLoading());
    try {
      final country = await _countries.getCountry(code);
      final neighbours = await _countries.getCountriesByCodes(country.borders);
      emit(CountryDetailLoaded(
        country: country,
        neighbours: neighbours,
        isFavorite: _favorites.isFavorite(country.code),
      ));
    } on Failure catch (e) {
      emit(CountryDetailError(e.message));
    }
  }

  Future<void> toggleFavorite() async {
    final current = state;
    if (current is! CountryDetailLoaded) return;
    final now = await _favorites.toggle(current.country);
    emit(current.copyWith(isFavorite: now));
  }
}
