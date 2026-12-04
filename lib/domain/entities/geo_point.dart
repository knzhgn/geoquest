import 'package:equatable/equatable.dart';

import 'country.dart';

/// Точка на земном шаре (градусы).
class GeoPoint extends Equatable {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  List<Object?> get props => [latitude, longitude];

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}

/// Страна и расстояние до неё от пользователя.
class NearbyCountry extends Equatable {
  const NearbyCountry(this.country, this.distanceKm);

  final Country country;
  final double distanceKm;

  @override
  List<Object?> get props => [country, distanceKm];
}
