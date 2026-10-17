import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geoquest/core/widgets/state_views.dart';
import 'package:geoquest/data/datasources/local/session_data_source.dart';
import 'package:geoquest/data/datasources/local/settings_data_source.dart';
import 'package:geoquest/data/repositories/local_auth_repository.dart';
import 'package:geoquest/domain/entities/countries_page.dart';
import 'package:geoquest/domain/entities/quiz.dart';
import 'package:geoquest/domain/repositories/country_repository.dart';
import 'package:geoquest/domain/repositories/quiz_repository.dart';
import 'package:geoquest/domain/services/quiz_generator.dart';
import 'package:geoquest/presentation/auth/auth_cubit.dart';
import 'package:geoquest/presentation/auth/login_screen.dart';
import 'package:geoquest/presentation/home/home_cubit.dart';
import 'package:geoquest/presentation/quiz/quiz_cubit.dart';
import 'package:geoquest/presentation/quiz/quiz_play_screen.dart';
import 'package:geoquest/presentation/settings/settings_provider.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures/country_fixtures.dart';

class MockCountryRepository extends Mock implements CountryRepository {}

class MockQuizRepository extends Mock implements QuizRepository {}

/// Оборачивает экран в провайдеры, которые обычно даёт GeoQuestApp.
Future<Widget> wrap(Widget child, {List<BlocProvider> blocs = const []}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsProvider(SettingsDataSource(prefs));
  final auth = AuthCubit(LocalAuthRepository(SessionDataSource(prefs)));
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      BlocProvider.value(value: auth),
      ...blocs,
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('Login: пустая форма показывает ошибки, верная — входит', (tester) async {
    await tester.pumpWidget(await wrap(const LoginScreen()));

    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();
    expect(find.text('Введите email'), findsOneWidget);
    expect(find.text('Минимум 6 символов'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login_email')), 'student@almau.edu.kz');
    await tester.enterText(find.byKey(const Key('login_password')), 'secret123');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    final auth = BlocProvider.of<AuthCubit>(tester.element(find.byType(LoginScreen)));
    expect(auth.state.isAuthenticated, isTrue);
    expect(auth.state.user!.email, 'student@almau.edu.kz');
  });

  testWidgets('ErrorView вызывает onRetry', (tester) async {
    var retried = 0;
    await tester.pumpWidget(await wrap(Scaffold(body: ErrorView(message: 'Ошибка', onRetry: () => retried++))));

    expect(find.text('Ошибка'), findsOneWidget);
    await tester.tap(find.text('Повторить'));
    expect(retried, 1);
  });

  testWidgets('Викторина: ответ подсвечивается и появляется кнопка «Далее»', (tester) async {
    final countries = MockCountryRepository();
    final quiz = MockQuizRepository();
    when(() => countries.getAllCountries()).thenAnswer((_) async => CountriesResult(testCountries));
    const config = QuizConfig(type: QuizType.countryToCapital, questionCount: 2);
    final cubit = QuizCubit(countries: countries, quiz: quiz, generator: QuizGenerator(Random(3)));

    // Запускаем до показа экрана, чтобы не ждать бесконечный спиннер загрузки.
    await cubit.start(config);
    await tester.pumpWidget(await wrap(
      const QuizPlayScreen(config: config),
      blocs: [BlocProvider<QuizCubit>.value(value: cubit)],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Вопрос 1 из 2'), findsOneWidget);
    expect(find.byKey(const Key('quiz_next')), findsNothing);

    final correct = cubit.state.current!.correctIndex;
    await tester.tap(find.byKey(Key('quiz_option_$correct')));
    await tester.pumpAndSettle();

    expect(find.text('Верно!'), findsOneWidget);
    expect(find.byKey(const Key('quiz_next')), findsOneWidget);
    expect(cubit.state.correctCount, 1);

    await tester.tap(find.byKey(const Key('quiz_next')));
    await tester.pumpAndSettle();
    expect(find.text('Вопрос 2 из 2'), findsOneWidget);
    await cubit.close();
  });

  test('Страна дня одинакова в течение дня и меняется на следующий', () {
    final morning = HomeCubit.pickCountryOfTheDay(testCountries, DateTime(2026, 10, 17, 8));
    final evening = HomeCubit.pickCountryOfTheDay(testCountries, DateTime(2026, 10, 17, 22));
    final tomorrow = HomeCubit.pickCountryOfTheDay(testCountries, DateTime(2026, 10, 18, 8));

    expect(morning, isNotNull);
    expect(morning, evening);
    expect(tomorrow, isNot(morning));
  });
}
