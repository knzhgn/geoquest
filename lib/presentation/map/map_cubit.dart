import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/country.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/repositories/country_repository.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/services/geo_math.dart';

enum MapStatus { loading, ready, failure }

/// Что сейчас с геопозицией пользователя.
enum LocationStatus { idle, locating, found, denied, deniedForever, serviceDisabled, unavailable }

class MapState extends Equatable {
  const MapState({
    this.status = MapStatus.loading,
    this.countries = const [],
    this.selected,
    this.userLocation,
    this.nearby = const [],
    this.locationStatus = LocationStatus.idle,
    this.fromCache = false,
    this.error,
  });

  final MapStatus status;

  /// Страны, у которых есть координаты, — по одному маркеру на страну.
  final List<Country> countries;
  final Country? selected;
  final GeoPoint? userLocation;

  /// Ближайшие к пользователю страны (после «где я?»).
  final List<NearbyCountry> nearby;
  final LocationStatus locationStatus;
  final bool fromCache;
  final String? error;

  MapState copyWith({
    MapStatus? status,
    List<Country>? countries,
    Country? Function()? selected,
    GeoPoint? userLocation,
    List<NearbyCountry>? nearby,
    LocationStatus? locationStatus,
    bool? fromCache,
    String? error,
  }) =>
      MapState(
        status: status ?? this.status,
        countries: countries ?? this.countries,
        selected: selected == null ? this.selected : selected(),
        userLocation: userLocation ?? this.userLocation,
        nearby: nearby ?? this.nearby,
        locationStatus: locationStatus ?? this.locationStatus,
        fromCache: fromCache ?? this.fromCache,
        error: error ?? this.error,
      );

  @override
  List<Object?> get props =>
      [status, countries, selected, userLocation, nearby, locationStatus, fromCache, error];
}

/// Карта мира: маркеры стран, выбранная страна, «где я?».
class MapCubit extends Cubit<MapState> {
  MapCubit({required CountryRepository countries, required LocationRepository location})
      : _countries = countries,
        _location = location,
        super(const MapState());

  final CountryRepository _countries;
  final LocationRepository _location;

  /// [focusCode] — сразу выбрать страну (переход «на карте» из карточки).
  Future<void> load({String? focusCode}) async {
    emit(const MapState());
    try {
      final result = await _countries.getAllCountries();
      final withCoords = result.countries
          .where((c) => c.latitude != null && c.longitude != null)
          .toList(growable: false);
      Country? focus;
      if (focusCode != null) {
        for (final c in withCoords) {
          if (c.code == focusCode.toUpperCase()) focus = c;
        }
      }
      emit(MapState(
        status: MapStatus.ready,
        countries: withCoords,
        selected: focus,
        fromCache: result.fromCache,
      ));
    } on Failure catch (e) {
      emit(MapState(status: MapStatus.failure, error: e.message));
    }
  }

  void select(Country? country) => emit(state.copyWith(selected: () => country));

  /// Определяет позицию пользователя и ближайшие страны.
  Future<void> locateMe() async {
    if (state.locationStatus == LocationStatus.locating) return;
    emit(state.copyWith(locationStatus: LocationStatus.locating));

    final result = await _location.getCurrentLocation();
    switch (result) {
      case LocationFound(:final point):
        final nearby = GeoMath.nearest(point, state.countries);
        emit(state.copyWith(
          locationStatus: LocationStatus.found,
          userLocation: point,
          nearby: nearby,
          selected: () => nearby.isEmpty ? state.selected : nearby.first.country,
        ));
      case LocationPermissionDenied(:final permanently):
        emit(state.copyWith(
          locationStatus: permanently ? LocationStatus.deniedForever : LocationStatus.denied,
        ));
      case LocationServiceDisabled():
        emit(state.copyWith(locationStatus: LocationStatus.serviceDisabled));
      case LocationUnavailable():
        emit(state.copyWith(locationStatus: LocationStatus.unavailable));
    }
  }

  /// Кнопка в подсказке об отказе: настройки приложения или геолокации.
  Future<void> openSettings() async {
    if (state.locationStatus == LocationStatus.serviceDisabled) {
      await _location.openLocationSettings();
    } else {
      await _location.openAppSettings();
    }
  }
}
