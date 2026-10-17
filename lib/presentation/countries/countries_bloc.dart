import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/countries_page.dart';
import '../../domain/entities/country.dart';
import '../../domain/repositories/country_repository.dart';

// ---------------- События ----------------

sealed class CountriesEvent extends Equatable {
  const CountriesEvent();

  @override
  List<Object?> get props => [];
}

/// Первый показ экрана (можно сразу задать регион из параметра маршрута).
class CountriesStarted extends CountriesEvent {
  const CountriesStarted({this.region, this.languageCode = 'ru'});

  final WorldRegion? region;
  final String languageCode;

  @override
  List<Object?> get props => [region, languageCode];
}

/// Пользователь печатает в строке поиска (обрабатывается с debounce).
class CountriesQueryChanged extends CountriesEvent {
  const CountriesQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class CountriesRegionChanged extends CountriesEvent {
  const CountriesRegionChanged(this.region);

  final WorldRegion? region;

  @override
  List<Object?> get props => [region];
}

/// Долистали до конца списка — нужна следующая страница.
class CountriesNextPageRequested extends CountriesEvent {
  const CountriesNextPageRequested();
}

/// Pull-to-refresh или кнопка «Повторить».
class CountriesRefreshed extends CountriesEvent {
  const CountriesRefreshed({this.force = true});

  final bool force;

  @override
  List<Object?> get props => [force];
}

// ---------------- Состояние ----------------

enum CountriesStatus { initial, loading, success, failure }

class CountriesState extends Equatable {
  const CountriesState({
    this.status = CountriesStatus.initial,
    this.items = const [],
    this.query = '',
    this.region,
    this.languageCode = 'ru',
    this.page = 0,
    this.hasMore = true,
    this.total = 0,
    this.isLoadingMore = false,
    this.fromCache = false,
    this.error,
  });

  final CountriesStatus status;
  final List<Country> items;
  final String query;
  final WorldRegion? region;
  final String languageCode;
  final int page;
  final bool hasMore;
  final int total;
  final bool isLoadingMore;
  final bool fromCache;
  final String? error;

  bool get isEmpty => status == CountriesStatus.success && items.isEmpty;

  CountriesState copyWith({
    CountriesStatus? status,
    List<Country>? items,
    String? query,
    WorldRegion? Function()? region,
    String? languageCode,
    int? page,
    bool? hasMore,
    int? total,
    bool? isLoadingMore,
    bool? fromCache,
    String? Function()? error,
  }) =>
      CountriesState(
        status: status ?? this.status,
        items: items ?? this.items,
        query: query ?? this.query,
        region: region != null ? region() : this.region,
        languageCode: languageCode ?? this.languageCode,
        page: page ?? this.page,
        hasMore: hasMore ?? this.hasMore,
        total: total ?? this.total,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        fromCache: fromCache ?? this.fromCache,
        error: error != null ? error() : this.error,
      );

  @override
  List<Object?> get props => [
        status, items, query, region, languageCode, page,
        hasMore, total, isLoadingMore, fromCache, error,
      ];
}

// ---------------- BLoC ----------------

/// Каталог стран: поиск с debounce, фильтр по региону,
/// бесконечная прокрутка (пагинация по 20) и pull-to-refresh.
class CountriesBloc extends Bloc<CountriesEvent, CountriesState> {
  CountriesBloc(this._repository) : super(const CountriesState()) {
    on<CountriesStarted>(_onStarted);
    // debounce: ждём паузу в наборе 400 мс; switchMap: если пришёл новый
    // запрос, результат старого уже не нужен — отменяем его обработку.
    on<CountriesQueryChanged>(
      _onQueryChanged,
      transformer: (events, mapper) =>
          events.debounce(debounceDuration).switchMap(mapper),
    );
    on<CountriesRegionChanged>(_onRegionChanged);
    on<CountriesNextPageRequested>(_onNextPage);
    on<CountriesRefreshed>(_onRefreshed);
  }

  final CountryRepository _repository;

  static const pageSize = 20;
  static const debounceDuration = Duration(milliseconds: 400);

  Future<void> _onStarted(CountriesStarted event, Emitter<CountriesState> emit) async {
    final next = state.copyWith(region: () => event.region, languageCode: event.languageCode);
    if (next != state) emit(next);
    await _loadFirstPage(emit);
  }

  Future<void> _onQueryChanged(
    CountriesQueryChanged event,
    Emitter<CountriesState> emit,
  ) async {
    if (event.query.trim() == state.query.trim() && state.status == CountriesStatus.success) {
      return;
    }
    emit(state.copyWith(query: event.query));
    await _loadFirstPage(emit);
  }

  Future<void> _onRegionChanged(
    CountriesRegionChanged event,
    Emitter<CountriesState> emit,
  ) async {
    if (event.region == state.region) return;
    emit(state.copyWith(region: () => event.region));
    await _loadFirstPage(emit);
  }

  Future<void> _onRefreshed(CountriesRefreshed event, Emitter<CountriesState> emit) =>
      _loadFirstPage(emit, forceRefresh: event.force);

  Future<void> _loadFirstPage(
    Emitter<CountriesState> emit, {
    bool forceRefresh = false,
  }) async {
    emit(state.copyWith(status: CountriesStatus.loading, error: () => null));
    try {
      final page = await _repository.searchCountries(
        query: state.query,
        region: state.region,
        languageCode: state.languageCode,
        page: 1,
        pageSize: pageSize,
        forceRefresh: forceRefresh,
      );
      emit(state.copyWith(
        status: CountriesStatus.success,
        items: page.items,
        page: 1,
        hasMore: page.hasMore,
        total: page.total,
        fromCache: page.fromCache,
      ));
    } on Failure catch (e) {
      emit(state.copyWith(
        status: CountriesStatus.failure,
        items: const [],
        error: () => e.message,
      ));
    }
  }

  Future<void> _onNextPage(
    CountriesNextPageRequested event,
    Emitter<CountriesState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore || state.status != CountriesStatus.success) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true));
    try {
      final next = await _repository.searchCountries(
        query: state.query,
        region: state.region,
        languageCode: state.languageCode,
        page: state.page + 1,
        pageSize: pageSize,
      );
      emit(state.copyWith(
        items: [...state.items, ...next.items],
        page: next.page,
        hasMore: next.hasMore,
        isLoadingMore: false,
      ));
    } on Failure {
      emit(state.copyWith(isLoadingMore: false));
    }
  }
}
