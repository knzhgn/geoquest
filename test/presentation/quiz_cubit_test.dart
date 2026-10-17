import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/error/failures.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/entities/quiz.dart';
import 'package:geoquest/domain/repositories/country_repository.dart';
import 'package:geoquest/domain/repositories/quiz_repository.dart';
import 'package:geoquest/domain/services/quiz_generator.dart';
import 'package:geoquest/presentation/quiz/quiz_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures/country_fixtures.dart';

class MockCountryRepository extends Mock implements CountryRepository {}

class MockQuizRepository extends Mock implements QuizRepository {}

void main() {
  late MockCountryRepository countries;
  late MockQuizRepository quiz;

  setUpAll(() => registerFallbackValue(QuizResult(
        type: QuizType.flagToCountry,
        region: null,
        total: 0,
        correct: 0,
        finishedAt: DateTime(2026),
      )));

  setUp(() {
    countries = MockCountryRepository();
    quiz = MockQuizRepository();
    when(() => countries.getAllCountries()).thenAnswer((_) async => CountriesResult(testCountries));
    when(() => quiz.saveResult(any())).thenAnswer((_) async {});
  });

  QuizCubit build() => QuizCubit(
        countries: countries,
        quiz: quiz,
        generator: QuizGenerator(Random(1)),
        clock: () => DateTime(2026, 10, 17),
      );

  blocTest<QuizCubit, QuizState>(
    'start: loading → inProgress с вопросами',
    build: build,
    act: (cubit) => cubit.start(const QuizConfig(questionCount: 3)),
    expect: () => [
      isA<QuizState>().having((s) => s.status, 'status', QuizStatus.loading),
      isA<QuizState>()
          .having((s) => s.status, 'status', QuizStatus.inProgress)
          .having((s) => s.questions.length, 'questions', 3),
    ],
  );

  test('правильный ответ увеличивает счёт, повторный ответ игнорируется', () async {
    final cubit = build();
    await cubit.start(const QuizConfig(questionCount: 3));
    final correct = cubit.state.current!.correctIndex;

    cubit.answer(correct);
    cubit.answer((correct + 1) % 4); // второй клик не считается

    expect(cubit.state.correctCount, 1);
    expect(cubit.state.selectedIndex, correct);
    expect(cubit.state.lastAnswerCorrect, isTrue);
    await cubit.close();
  });

  test('после последнего вопроса результат сохраняется в историю', () async {
    final cubit = build();
    await cubit.start(const QuizConfig(questionCount: 2, region: WorldRegion.europe));

    for (var i = 0; i < 2; i++) {
      final q = cubit.state.current!;
      cubit.answer(i == 0 ? q.correctIndex : (q.correctIndex + 1) % 4);
      await cubit.next();
    }

    expect(cubit.state.status, QuizStatus.finished);
    expect(cubit.state.percent, 50);
    final saved = verify(() => quiz.saveResult(captureAny())).captured.single as QuizResult;
    expect(saved.correct, 1);
    expect(saved.total, 2);
    expect(saved.region, WorldRegion.europe);
    await cubit.close();
  });

  blocTest<QuizCubit, QuizState>(
    'мало стран → failure без текста ошибки',
    setUp: () => when(() => countries.getAllCountries())
        .thenAnswer((_) async => CountriesResult(testCountries.take(2).toList())),
    build: build,
    act: (cubit) => cubit.start(const QuizConfig()),
    expect: () => [
      isA<QuizState>().having((s) => s.status, 'status', QuizStatus.loading),
      isA<QuizState>()
          .having((s) => s.status, 'status', QuizStatus.failure)
          .having((s) => s.error, 'error', isNull),
    ],
  );

  blocTest<QuizCubit, QuizState>(
    'ошибка сети → failure с текстом',
    setUp: () => when(() => countries.getAllCountries()).thenThrow(const NetworkFailure('offline')),
    build: build,
    act: (cubit) => cubit.start(const QuizConfig()),
    expect: () => [
      isA<QuizState>().having((s) => s.status, 'status', QuizStatus.loading),
      isA<QuizState>().having((s) => s.error, 'error', 'offline'),
    ],
  );
}
