// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'country_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CountryModel _$CountryModelFromJson(Map<String, dynamic> json) => CountryModel(
  name: CountryNameModel.fromJson(json['name'] as Map<String, dynamic>),
  cca3: json['cca3'] as String,
  flags: FlagsModel.fromJson(json['flags'] as Map<String, dynamic>),
  capital:
      (json['capital'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      [],
  region: json['region'] as String? ?? '',
  subregion: json['subregion'] as String?,
  population: (json['population'] as num?)?.toInt() ?? 0,
  area: (json['area'] as num?)?.toDouble(),
  latlng:
      (json['latlng'] as List<dynamic>?)
          ?.map((e) => (e as num).toDouble())
          .toList() ??
      [],
  languages:
      (json['languages'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      {},
  currencies: (json['currencies'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, CurrencyModel.fromJson(e as Map<String, dynamic>)),
  ),
  borders:
      (json['borders'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      [],
  timezones:
      (json['timezones'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      [],
  translations: (json['translations'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, CountryNameModel.fromJson(e as Map<String, dynamic>)),
  ),
);

Map<String, dynamic> _$CountryModelToJson(
  CountryModel instance,
) => <String, dynamic>{
  'name': instance.name.toJson(),
  'cca3': instance.cca3,
  'flags': instance.flags.toJson(),
  'capital': instance.capital,
  'region': instance.region,
  'subregion': ?instance.subregion,
  'population': instance.population,
  'area': ?instance.area,
  'latlng': instance.latlng,
  'languages': instance.languages,
  'currencies': ?instance.currencies?.map((k, e) => MapEntry(k, e.toJson())),
  'borders': instance.borders,
  'timezones': instance.timezones,
  'translations': ?instance.translations?.map(
    (k, e) => MapEntry(k, e.toJson()),
  ),
};

CountryNameModel _$CountryNameModelFromJson(Map<String, dynamic> json) =>
    CountryNameModel(
      common: json['common'] as String,
      official: json['official'] as String? ?? '',
    );

Map<String, dynamic> _$CountryNameModelToJson(CountryNameModel instance) =>
    <String, dynamic>{'common': instance.common, 'official': instance.official};

FlagsModel _$FlagsModelFromJson(Map<String, dynamic> json) => FlagsModel(
  png: json['png'] as String,
  svg: json['svg'] as String?,
  alt: json['alt'] as String?,
);

Map<String, dynamic> _$FlagsModelToJson(FlagsModel instance) =>
    <String, dynamic>{
      'png': instance.png,
      'svg': ?instance.svg,
      'alt': ?instance.alt,
    };

CurrencyModel _$CurrencyModelFromJson(Map<String, dynamic> json) =>
    CurrencyModel(
      name: json['name'] as String? ?? '',
      symbol: json['symbol'] as String?,
    );

Map<String, dynamic> _$CurrencyModelToJson(CurrencyModel instance) =>
    <String, dynamic>{'name': instance.name, 'symbol': ?instance.symbol};
