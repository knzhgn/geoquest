import 'package:equatable/equatable.dart';

/// Страна — сущность доменного слоя.
///
/// Чистый Dart: ничего не знает про JSON, Hive и Flutter.
/// Данные приходят из сети (см. CountriesApi) и преобразуются в Country в слое data.
class Country extends Equatable {
  const Country({
    required this.code,
    required this.nameEn,
    required this.nameRu,
    required this.officialName,
    required this.capital,
    required this.region,
    required this.subregion,
    required this.population,
    required this.area,
    required this.flagUrl,
    required this.flagDescription,
    required this.latitude,
    required this.longitude,
    required this.languages,
    required this.currencies,
    required this.borders,
    required this.timezones,
  });

  /// Трёхбуквенный код ISO 3166-1 alpha-3, например KAZ.
  final String code;
  final String nameEn;
  final String nameRu;
  final String officialName;

  /// Столица; у некоторых территорий её нет.
  final String? capital;
  final String region;
  final String? subregion;
  final int population;

  /// Площадь, км².
  final double? area;
  final String flagUrl;
  final String? flagDescription;
  final double? latitude;
  final double? longitude;
  final List<String> languages;
  final List<String> currencies;

  /// Коды соседних стран (alpha-3).
  final List<String> borders;
  final List<String> timezones;

  bool get hasCapital => capital != null && capital!.isNotEmpty;

  /// Плотность населения, чел./км².
  double? get density =>
      (area == null || area == 0) ? null : population / area!;

  /// Название на языке интерфейса.
  String displayName(String languageCode) =>
      languageCode == 'ru' && nameRu.isNotEmpty ? nameRu : nameEn;

  @override
  List<Object?> get props => [code, nameEn, population, capital];
}
