import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/data/datasources/local/favorites_data_source.dart';
import 'package:geoquest/data/datasources/local/quiz_history_data_source.dart';
import 'package:geoquest/data/datasources/local/session_data_source.dart';
import 'package:geoquest/data/datasources/local/settings_data_source.dart';
import 'package:geoquest/data/datasources/remote/user_firestore_data_source.dart';
import 'package:geoquest/data/models/country_mapper.dart';
import 'package:geoquest/data/repositories/favorites_repository_impl.dart';
import 'package:geoquest/data/repositories/local_auth_repository.dart';
import 'package:geoquest/data/repositories/quiz_repository_impl.dart';
import 'package:geoquest/domain/entities/quiz.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fixtures/country_fixtures.dart';

/// Простая in-memory замена Hive-источника избранного.
class FakeFavoritesDataSource implements FavoritesDataSource {
  final _store = <String, Map<String, dynamic>>{};

  @override
  List<Map<String, dynamic>> readAll() => _store.values.toList();

  @override
  bool contains(String code) => _store.containsKey(code);

  @override
  Future<void> put(String code, Map<String, dynamic> json) async {
    _store[code] = json;
  }

  @override
  Future<void> remove(String code) async {
    _store.remove(code);
  }
}

class FakeQuizHistoryDataSource implements QuizHistoryDataSource {
  final _items = <Map<String, dynamic>>[];

  @override
  Future<void> add(Map<String, dynamic> json) async {
    _items.insert(0, json);
  }

  @override
  List<Map<String, dynamic>> readAll() => List.of(_items);

  @override
  Future<void> clear() async => _items.clear();
}

/// In-memory замена Firestore.
class FakeCloud implements UserCloudStore {
  final favorites = <String, Map<String, dynamic>>{};
  final results = <String, Map<String, dynamic>>{};
  final tokens = <String>[];

  @override
  Future<void> upsertProfile({required String uid, required String name, required String email}) async {}

  @override
  Future<void> addFcmToken(String uid, String token) async => tokens.add(token);

  @override
  Future<List<Map<String, dynamic>>> fetchFavorites(String uid) async => favorites.values.toList();

  @override
  Future<void> putFavorite(String uid, String code, Map<String, dynamic> country) async {
    favorites[code] = country;
  }

  @override
  Future<void> removeFavorite(String uid, String code) async {
    favorites.remove(code);
  }

  @override
  Future<List<Map<String, dynamic>>> fetchQuizResults(String uid) async => results.values.toList();

  @override
  Future<void> putQuizResult(String uid, Map<String, dynamic> result) async {
    results[result['finishedAt'] as String] = result;
  }
}

void main() {
  group('LocalAuthRepository', () {
    late LocalAuthRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repository = LocalAuthRepository(SessionDataSource(await SharedPreferences.getInstance()));
    });

    test('вход сохраняет пользователя, выход — очищает', () async {
      expect(repository.currentUser, isNull);

      final user = await repository.signIn(email: ' Aru@Mail.KZ ', password: 'secret1');
      expect(user.email, 'aru@mail.kz');
      expect(user.name, 'aru'); // имя не указано — берём из email
      expect(repository.currentUser, user);

      await repository.signOut();
      expect(repository.currentUser, isNull);
    });

    test('некорректный email и короткий пароль', () async {
      await expectLater(
        repository.signIn(email: 'not-an-email', password: 'secret1'),
        throwsA(isA<AuthFailure>()),
      );
      await expectLater(
        repository.signIn(email: 'a@b.kz', password: '123'),
        throwsA(isA<AuthFailure>()),
      );
    });
  });

  group('FavoritesRepositoryImpl', () {
    test('toggle добавляет/удаляет, watch присылает изменения', () async {
      final repository = FavoritesRepositoryImpl(FakeFavoritesDataSource());
      final kaz = testCountry('KAZ', region: 'Asia');

      final emitted = <int>[];
      final sub = repository.watch().listen((list) => emitted.add(list.length));

      expect(await repository.toggle(kaz), isTrue);
      expect(repository.isFavorite('KAZ'), isTrue);
      expect(repository.getFavorites().single.nameRu, kaz.nameRu);

      expect(await repository.toggle(kaz), isFalse);
      expect(repository.getFavorites(), isEmpty);

      await Future<void>.delayed(Duration.zero);
      expect(emitted, [0, 1, 0]);
      await sub.cancel();
    });
  });

  group('Синхронизация с облаком (Firestore)', () {
    test('избранное: после входа объединяется с облаком в обе стороны', () async {
      final cloud = FakeCloud();
      final local = FakeFavoritesDataSource();
      String? uid;
      final repository = FavoritesRepositoryImpl(local, cloud: cloud, currentUserId: () => uid);

      // До входа: KAZ добавлен только на телефоне; в облаке уже есть JPN.
      await repository.toggle(testCountry('KAZ', region: 'Asia'));
      cloud.favorites['JPN'] = CountryMapper.toMap(testCountry('JPN', region: 'Asia'));
      expect(cloud.favorites.keys, ['JPN']);

      uid = 'user-1';
      await repository.syncWithCloud('user-1');
      await Future<void>.delayed(Duration.zero);

      expect(repository.getFavorites().map((c) => c.code), containsAll(['KAZ', 'JPN']));
      expect(cloud.favorites.keys, containsAll(['KAZ', 'JPN']));

      // После входа изменения сразу уходят в облако.
      await repository.toggle(testCountry('FRA'));
      await repository.toggle(testCountry('KAZ', region: 'Asia'));
      await Future<void>.delayed(Duration.zero);
      expect(cloud.favorites.keys, unorderedEquals(['JPN', 'FRA']));

      await repository.clearLocal();
      expect(repository.getFavorites(), isEmpty);
    });

    test('результаты викторин сохраняются в облако для вошедшего пользователя', () async {
      final cloud = FakeCloud();
      final repository = QuizRepositoryImpl(
        FakeQuizHistoryDataSource(),
        cloud: cloud,
        currentUserId: () => 'user-1',
      );
      await repository.saveResult(QuizResult(
        type: QuizType.flagToCountry,
        region: null,
        total: 10,
        correct: 7,
        finishedAt: DateTime(2026, 10, 17),
      ));
      await Future<void>.delayed(Duration.zero);
      expect(cloud.results.values.single['correct'], 7);
    });
  });

  group('QuizRepositoryImpl', () {
    test('история и лучший результат', () async {
      final repository = QuizRepositoryImpl(FakeQuizHistoryDataSource());
      expect(repository.bestPercent(), isNull);

      for (final correct in [3, 9, 6]) {
        await repository.saveResult(QuizResult(
          type: QuizType.countryToCapital,
          region: null,
          total: 10,
          correct: correct,
          finishedAt: DateTime(2026, 10, correct),
        ));
      }

      expect(repository.getHistory(), hasLength(3));
      expect(repository.getHistory().first.type, QuizType.countryToCapital);
      expect(repository.bestPercent(), 90);
    });
  });

  group('SettingsDataSource', () {
    test('значения по умолчанию и сохранение', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsDataSource(await SharedPreferences.getInstance());

      expect(settings.themeMode, ThemeMode.system);
      expect(settings.languageCode, 'ru');
      expect(settings.quizLength, 10);

      await settings.setThemeMode(ThemeMode.dark);
      await settings.setLanguageCode('en');
      await settings.setQuizLength(15);

      final reopened = SettingsDataSource(await SharedPreferences.getInstance());
      expect(reopened.themeMode, ThemeMode.dark);
      expect(reopened.languageCode, 'en');
      expect(reopened.quizLength, 15);
    });
  });
}
