import 'package:equatable/equatable.dart';

import 'country.dart';

/// Одна страница результатов поиска.
class CountriesPage extends Equatable {
  const CountriesPage({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.total,
    this.fromCache = false,
  });

  final List<Country> items;
  final int page;
  final bool hasMore;

  /// Сколько всего стран подходит под фильтр.
  final int total;

  /// true — данные взяты из локального кэша (сети не было).
  final bool fromCache;

  @override
  List<Object?> get props => [items, page, hasMore, total, fromCache];
}

/// Полный список стран и откуда он получен.
class CountriesResult extends Equatable {
  const CountriesResult(this.countries, {this.fromCache = false});

  final List<Country> countries;
  final bool fromCache;

  @override
  List<Object?> get props => [countries, fromCache];
}

/// Регионы мира в терминах REST Countries.
enum WorldRegion {
  africa('Africa'),
  americas('Americas'),
  asia('Asia'),
  europe('Europe'),
  oceania('Oceania');

  const WorldRegion(this.apiName);

  final String apiName;

  static WorldRegion? fromApi(String? value) {
    for (final region in values) {
      if (region.apiName == value || region.name == value) return region;
    }
    return null;
  }
}
