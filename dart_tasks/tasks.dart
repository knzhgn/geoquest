// Неделя 1: небольшие задачи на Dart.
// Запуск: dart run dart_tasks/tasks.dart
//
// Темы: null safety, классы, коллекции, async/await.

// ignore_for_file: avoid_print

import 'dart:async';

// ---------------------------------------------------------------------------
// Задача 1. Null safety
// Вернуть длину названия столицы или 0, если столицы нет.
// ---------------------------------------------------------------------------
int capitalLength(String? capital) => capital?.length ?? 0;

/// Безопасное «первое значение» списка: null вместо исключения.
T? firstOrNullOf<T>(List<T> items) => items.isEmpty ? null : items.first;

// ---------------------------------------------------------------------------
// Задача 2. Классы: конструкторы, геттеры, наследование, toString
// ---------------------------------------------------------------------------
class Place {
  const Place(this.name, {required this.population, this.area});

  final String name;
  final int population;
  final double? area; // может быть неизвестна

  double? get density => area == null || area == 0 ? null : population / area!;

  @override
  String toString() => '$name (население: $population)';
}

class CountryInfo extends Place {
  const CountryInfo(
    super.name, {
    required super.population,
    super.area,
    required this.capital,
    required this.region,
  });

  /// Именованный конструктор из Map (как будто это JSON).
  factory CountryInfo.fromMap(Map<String, Object?> map) => CountryInfo(
        map['name'] as String,
        population: map['population'] as int? ?? 0,
        area: (map['area'] as num?)?.toDouble(),
        capital: map['capital'] as String?,
        region: map['region'] as String? ?? 'Unknown',
      );

  final String? capital;
  final String region;

  @override
  String toString() => '$name, столица: ${capital ?? 'нет'}, регион: $region';
}

// ---------------------------------------------------------------------------
// Задача 3. Коллекции: where / map / fold / sort / groupBy вручную / Set / Map
// ---------------------------------------------------------------------------
final rawCountries = <Map<String, Object?>>[
  {'name': 'Kazakhstan', 'population': 20000000, 'area': 2724900, 'capital': 'Astana', 'region': 'Asia'},
  {'name': 'Uzbekistan', 'population': 36000000, 'area': 447400, 'capital': 'Tashkent', 'region': 'Asia'},
  {'name': 'Germany', 'population': 83000000, 'area': 357114, 'capital': 'Berlin', 'region': 'Europe'},
  {'name': 'France', 'population': 68000000, 'area': 551695, 'capital': 'Paris', 'region': 'Europe'},
  {'name': 'Brazil', 'population': 203000000, 'area': 8515767, 'capital': 'Brasília', 'region': 'Americas'},
  {'name': 'Antarctica', 'population': 1000, 'region': 'Antarctic'}, // нет столицы и площади
];

Map<String, List<CountryInfo>> groupByRegion(List<CountryInfo> countries) {
  final result = <String, List<CountryInfo>>{};
  for (final c in countries) {
    result.putIfAbsent(c.region, () => []).add(c);
  }
  return result;
}

int totalPopulation(Iterable<CountryInfo> countries) =>
    countries.fold(0, (sum, c) => sum + c.population);

List<CountryInfo> topByPopulation(List<CountryInfo> countries, int n) =>
    ([...countries]..sort((a, b) => b.population.compareTo(a.population))).take(n).toList();

// ---------------------------------------------------------------------------
// Задача 4. async/await: имитация загрузки по сети, таймаут, Future.wait, Stream
// ---------------------------------------------------------------------------
Future<CountryInfo> fetchCountry(String name, {Duration delay = const Duration(milliseconds: 300)}) async {
  await Future<void>.delayed(delay);
  final map = rawCountries.firstWhere(
    (m) => m['name'] == name,
    orElse: () => throw ArgumentError('Страна $name не найдена'),
  );
  return CountryInfo.fromMap(map);
}

Stream<int> countdown(int from) async* {
  for (var i = from; i > 0; i--) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    yield i;
  }
}

Future<void> main() async {
  print('--- 1. Null safety ---');
  print(capitalLength('Astana')); // 6
  print(capitalLength(null)); // 0
  print(firstOrNullOf(<String>[])); // null

  print('\n--- 2. Классы ---');
  final countries = rawCountries.map(CountryInfo.fromMap).toList();
  for (final c in countries) {
    final density = c.density;
    print('$c; плотность: ${density == null ? 'неизвестна' : density.toStringAsFixed(1)}');
  }

  print('\n--- 3. Коллекции ---');
  final withCapital = countries.where((c) => c.capital != null).map((c) => c.capital!).toList();
  print('Столицы: $withCapital');
  print('Регионы (Set): ${countries.map((c) => c.region).toSet()}');
  groupByRegion(countries).forEach((region, list) {
    print('$region: ${list.length} стран, население ${totalPopulation(list)}');
  });
  print('Топ-3 по населению: ${topByPopulation(countries, 3).map((c) => c.name).join(', ')}');

  print('\n--- 4. async/await ---');
  final kz = await fetchCountry('Kazakhstan');
  print('Загружено: $kz');

  // Параллельная загрузка
  final stopwatch = Stopwatch()..start();
  final several = await Future.wait([
    fetchCountry('Germany'),
    fetchCountry('France'),
    fetchCountry('Brazil'),
  ]);
  print('Параллельно за ${stopwatch.elapsedMilliseconds} мс: ${several.map((c) => c.name)}');

  // Обработка ошибок и таймаута
  try {
    await fetchCountry('Atlantis');
  } on ArgumentError catch (e) {
    print('Ошибка: ${e.message}');
  }
  try {
    await fetchCountry('Kazakhstan', delay: const Duration(seconds: 2))
        .timeout(const Duration(milliseconds: 500));
  } on TimeoutException {
    print('Таймаут: сервер не ответил за 500 мс');
  }

  // Stream
  await for (final n in countdown(3)) {
    print('Старт викторины через $n…');
  }
  print('Поехали!');
}
