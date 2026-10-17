import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/entities/quiz.dart';
import 'package:geoquest/domain/services/quiz_generator.dart';

import '../fixtures/country_fixtures.dart';

void main() {
  late QuizGenerator generator;

  setUp(() => generator = QuizGenerator(Random(42)));

  test('создаёт нужное число вопросов по 4 разных варианта', () {
    final questions = generator.generate(
      countries: testCountries,
      config: const QuizConfig(questionCount: 5),
    );

    expect(questions, hasLength(5));
    for (final q in questions) {
      expect(q.options, hasLength(4));
      expect(q.options.map((c) => c.code).toSet(), hasLength(4));
      expect(q.options, contains(q.answer));
      expect(q.correctIndex, greaterThanOrEqualTo(0));
    }
    // Правильные ответы не повторяются.
    expect(questions.map((q) => q.answer.code).toSet(), hasLength(5));
  });

  test('вопросов не больше, чем стран', () {
    final questions = generator.generate(
      countries: testCountries,
      config: const QuizConfig(questionCount: 100),
    );
    expect(questions, hasLength(testCountries.length));
  });

  test('фильтр по региону: все ответы из выбранного региона', () {
    final questions = generator.generate(
      countries: testCountries,
      config: const QuizConfig(region: WorldRegion.europe, questionCount: 10),
    );
    expect(questions, hasLength(6));
    expect(questions.every((q) => q.answer.region == 'Europe'), isTrue);
  });

  test('неправильные варианты по возможности из того же региона', () {
    final questions = generator.generate(
      countries: testCountries,
      config: const QuizConfig(questionCount: 12),
    );
    final europe = questions.where((q) => q.answer.region == 'Europe');
    for (final q in europe) {
      expect(q.options.every((c) => c.region == 'Europe'), isTrue);
    }
  });

  test('вопросы про столицы пропускают страны без столицы', () {
    final countries = [
      ...testCountries,
      testCountry('ATA', capital: '', region: 'Europe'),
    ];
    final questions = generator.generate(
      countries: countries,
      config: const QuizConfig(type: QuizType.countryToCapital, questionCount: 50),
    );
    expect(questions.any((q) => q.answer.code == 'ATA'), isFalse);
    expect(questions.expand((q) => q.options).any((c) => c.code == 'ATA'), isFalse);
  });

  test('слишком мало стран — пустой список', () {
    final questions = generator.generate(
      countries: testCountries.take(3).toList(),
      config: const QuizConfig(),
    );
    expect(questions, isEmpty);
  });

  test('QuizResult.percent', () {
    final r = QuizResult(
      type: QuizType.flagToCountry,
      region: null,
      total: 8,
      correct: 6,
      finishedAt: DateTime(2026),
    );
    expect(r.percent, 75);
  });
}
