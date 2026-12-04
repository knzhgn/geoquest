import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../domain/entities/geo_point.dart';
import '../../domain/repositories/location_repository.dart';

/// Геопозиция через плагин geolocator (Android: FusedLocationProvider,
/// web: navigator.geolocation).
class GeolocatorLocationRepository implements LocationRepository {
  const GeolocatorLocationRepository();

  @override
  Future<LocationResult> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationServiceDisabled();
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        // Системный диалог «Разрешить доступ к геоданным?».
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
          return const LocationPermissionDenied();
        case LocationPermission.deniedForever:
          return const LocationPermissionDenied(permanently: true);
        case LocationPermission.whileInUse:
        case LocationPermission.always:
        case LocationPermission.unableToDetermine:
          break;
      }

      final position = await Geolocator.getCurrentPosition(
        // Город/страна — высокая точность не нужна, зато быстрее и экономнее.
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LocationFound(GeoPoint(position.latitude, position.longitude));
    } on TimeoutException {
      // Свежей позиции нет — пробуем последнюю известную.
      final last = await _lastKnown();
      return last == null ? const LocationUnavailable('timeout') : LocationFound(last);
    } on Object catch (e) {
      return LocationUnavailable('$e');
    }
  }

  Future<GeoPoint?> _lastKnown() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : GeoPoint(p.latitude, p.longitude);
    } on Object {
      return null; // В браузере метода нет.
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
