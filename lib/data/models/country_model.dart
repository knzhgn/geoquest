import 'package:json_annotation/json_annotation.dart';

import '../../domain/entities/country.dart';

part 'country_model.g.dart';

/// DTO страны в формате REST Countries v3 / mledoze/countries.
///
/// Структура классов повторяет JSON один в один, поэтому
/// `toJson()` выдаёт тот же формат, что пришёл с сервера, —
/// так ответ API можно положить в кэш Hive и потом прочитать обратно.
///
/// Код сериализации генерируется json_serializable:
/// `dart run build_runner build --delete-conflicting-outputs`.
@JsonSerializable(explicitToJson: true, includeIfNull: false)
class CountryModel {
  const CountryModel({
    required this.name,
    required this.cca3,
    required this.flags,
    this.capital = const [],
    this.region = '',
    this.subregion,
    this.population = 0,
    this.area,
    this.latlng = const [],
    this.languages = const {},
    this.currencies,
    this.borders = const [],
    this.timezones = const [],
    this.translations,
  });

  factory CountryModel.fromJson(Map<String, dynamic> json) =>
      _$CountryModelFromJson(json);

  final CountryNameModel name;
  final String cca3;
  final FlagsModel flags;

  @JsonKey(defaultValue: <String>[])
  final List<String> capital;

  @JsonKey(defaultValue: '')
  final String region;
  final String? subregion;

  @JsonKey(defaultValue: 0)
  final int population;
  final double? area;

  @JsonKey(defaultValue: <double>[])
  final List<double> latlng;

  @JsonKey(defaultValue: <String, String>{})
  final Map<String, String> languages;
  final Map<String, CurrencyModel>? currencies;

  @JsonKey(defaultValue: <String>[])
  final List<String> borders;

  @JsonKey(defaultValue: <String>[])
  final List<String> timezones;

  /// Переводы названия; нам нужен ключ `rus`.
  final Map<String, CountryNameModel>? translations;

  Map<String, dynamic> toJson() => _$CountryModelToJson(this);

  /// DTO → доменная сущность.
  Country toEntity() => Country(
        code: cca3,
        nameEn: name.common,
        nameRu: translations?['rus']?.common ?? name.common,
        officialName: name.official,
        capital: capital.isEmpty ? null : capital.first,
        region: region,
        subregion: subregion,
        population: population,
        area: area,
        flagUrl: flags.png,
        flagDescription: flags.alt,
        latitude: latlng.length == 2 ? latlng[0] : null,
        longitude: latlng.length == 2 ? latlng[1] : null,
        languages: languages.values.toList(),
        currencies: [
          for (final entry in (currencies ?? const <String, CurrencyModel>{}).entries)
            entry.value.symbol == null
                ? '${entry.value.name} (${entry.key})'
                : '${entry.value.name}, ${entry.value.symbol} (${entry.key})',
        ],
        borders: borders,
        timezones: timezones,
      );
}

@JsonSerializable(includeIfNull: false)
class CountryNameModel {
  const CountryNameModel({required this.common, required this.official});

  factory CountryNameModel.fromJson(Map<String, dynamic> json) =>
      _$CountryNameModelFromJson(json);

  final String common;

  @JsonKey(defaultValue: '')
  final String official;

  Map<String, dynamic> toJson() => _$CountryNameModelToJson(this);
}

@JsonSerializable(includeIfNull: false)
class FlagsModel {
  const FlagsModel({required this.png, this.svg, this.alt});

  factory FlagsModel.fromJson(Map<String, dynamic> json) =>
      _$FlagsModelFromJson(json);

  final String png;
  final String? svg;
  final String? alt;

  Map<String, dynamic> toJson() => _$FlagsModelToJson(this);
}

@JsonSerializable(includeIfNull: false)
class CurrencyModel {
  const CurrencyModel({required this.name, this.symbol});

  factory CurrencyModel.fromJson(Map<String, dynamic> json) =>
      _$CurrencyModelFromJson(json);

  @JsonKey(defaultValue: '')
  final String name;
  final String? symbol;

  Map<String, dynamic> toJson() => _$CurrencyModelToJson(this);
}
