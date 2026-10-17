import '../../domain/entities/country.dart';

/// Сериализация доменной сущности [Country] для локального хранения
/// (избранное). Формат свой, плоский — не путать с форматом API.
abstract final class CountryMapper {
  static Map<String, dynamic> toMap(Country c) => {
        'code': c.code,
        'nameEn': c.nameEn,
        'nameRu': c.nameRu,
        'officialName': c.officialName,
        'capital': c.capital,
        'region': c.region,
        'subregion': c.subregion,
        'population': c.population,
        'area': c.area,
        'flagUrl': c.flagUrl,
        'flagDescription': c.flagDescription,
        'latitude': c.latitude,
        'longitude': c.longitude,
        'languages': c.languages,
        'currencies': c.currencies,
        'borders': c.borders,
        'timezones': c.timezones,
      };

  static Country fromMap(Map<String, dynamic> m) => Country(
        code: m['code'] as String,
        nameEn: m['nameEn'] as String,
        nameRu: m['nameRu'] as String? ?? m['nameEn'] as String,
        officialName: m['officialName'] as String? ?? '',
        capital: m['capital'] as String?,
        region: m['region'] as String? ?? '',
        subregion: m['subregion'] as String?,
        population: (m['population'] as num?)?.toInt() ?? 0,
        area: (m['area'] as num?)?.toDouble(),
        flagUrl: m['flagUrl'] as String,
        flagDescription: m['flagDescription'] as String?,
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        languages: _strings(m['languages']),
        currencies: _strings(m['currencies']),
        borders: _strings(m['borders']),
        timezones: _strings(m['timezones']),
      );

  static List<String> _strings(Object? value) =>
      value is List ? value.map((e) => e.toString()).toList() : const [];
}
