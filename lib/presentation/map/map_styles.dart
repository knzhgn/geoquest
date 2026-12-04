/// Стили Google Maps (JSON из Map Style Wizard).
abstract final class MapStyles {
  /// Тёмная карта для тёмной темы приложения.
  static const dark = '''
[
  {"elementType": "geometry", "stylers": [{"color": "#1d2c3c"}]},
  {"elementType": "labels.text.fill", "stylers": [{"color": "#9fb3c8"}]},
  {"elementType": "labels.text.stroke", "stylers": [{"color": "#1a2633"}]},
  {"featureType": "administrative.country", "elementType": "geometry.stroke", "stylers": [{"color": "#5b7083"}]},
  {"featureType": "landscape", "elementType": "geometry", "stylers": [{"color": "#22344a"}]},
  {"featureType": "poi", "stylers": [{"visibility": "off"}]},
  {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#2f4560"}]},
  {"featureType": "transit", "stylers": [{"visibility": "off"}]},
  {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#0e1626"}]},
  {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#4e6d8c"}]}
]
''';
}
