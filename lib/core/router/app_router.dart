import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/countries_page.dart';
import '../../domain/entities/quiz.dart';
import '../../presentation/auth/auth_cubit.dart';
import '../../presentation/auth/login_screen.dart';
import '../../presentation/countries/countries_bloc.dart';
import '../../presentation/countries/countries_screen.dart';
import '../../presentation/country_detail/country_detail_cubit.dart';
import '../../presentation/country_detail/country_detail_screen.dart';
import '../../presentation/favorites/favorites_screen.dart';
import '../../presentation/home/home_cubit.dart';
import '../../presentation/home/home_screen.dart';
import '../../presentation/map/map_cubit.dart';
import '../../presentation/map/map_screen.dart';
import '../../presentation/quiz/quiz_cubit.dart';
import '../../presentation/quiz/quiz_history_cubit.dart';
import '../../presentation/quiz/quiz_play_screen.dart';
import '../../presentation/quiz/quiz_setup_screen.dart';
import '../../presentation/settings/settings_provider.dart';
import '../../presentation/settings/settings_screen.dart';
import '../../presentation/shake/shake_cubit.dart';
import '../../presentation/shell/app_shell.dart';
import '../../presentation/state_demo/state_demo_screen.dart';
import '../di/injector.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Навигация на GoRouter (Navigator 2.0):
///
/// * параметры пути — `/countries/:code`;
/// * query-параметры — `/countries?region=Europe`, `/quiz/play?type=...`;
/// * вложенная навигация — StatefulShellRoute: у каждой вкладки нижней
///   панели свой стек экранов, который сохраняется при переключении;
/// * redirect — без входа доступен только /login; после входа
///   возвращаем пользователя туда, куда он шёл (`?from=`).
GoRouter createRouter(AuthCubit auth) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.home,
    refreshListenable: _StreamListenable(auth.stream),
    redirect: (context, state) {
      final loggedIn = auth.state.isAuthenticated;
      final atLogin = state.matchedLocation == Routes.login;

      if (!loggedIn) {
        if (atLogin) return null;
        final from = state.uri.toString();
        return from == Routes.home
            ? Routes.login
            : Uri(path: Routes.login, queryParameters: {'from': from}).toString();
      }
      if (atLogin) return state.uri.queryParameters['from'] ?? Routes.home;
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      // Карта (неделя 9) — на корневом навигаторе, поверх вкладок.
      // Открывается с главной и из карточки страны: /map?focus=KAZ.
      GoRoute(
        path: Routes.map,
        name: 'map',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<MapCubit>()..load(focusCode: state.uri.queryParameters['focus']),
          child: const MapScreen(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          // 0 — Главная
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                name: 'home',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(create: (_) => sl<HomeCubit>()..load()),
                    // Встряхивание — только на телефоне (неделя 11).
                    if (!kIsWeb) BlocProvider(create: (_) => sl<ShakeCubit>()..start()),
                  ],
                  child: const HomeScreen(),
                ),
              ),
            ],
          ),
          // 1 — Страны
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.countries,
                name: 'countries',
                builder: (context, state) {
                  final region = WorldRegion.fromApi(state.uri.queryParameters['region']);
                  return BlocProvider(
                    // key: при переходе с другим регионом создаём новый BLoC.
                    key: ValueKey(region),
                    create: (context) => sl<CountriesBloc>()
                      ..add(CountriesStarted(
                        region: region,
                        languageCode: context.read<SettingsProvider>().languageCode,
                      )),
                    child: const CountriesScreen(),
                  );
                },
                routes: [_detailRoute('countryDetail')],
              ),
            ],
          ),
          // 2 — Викторина
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.quiz,
                name: 'quiz',
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<QuizHistoryCubit>()..load(),
                  child: const QuizSetupScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'play',
                    name: 'quizPlay',
                    // Игра открывается поверх нижней панели — на корневом навигаторе.
                    parentNavigatorKey: _rootKey,
                    builder: (context, state) {
                      final q = state.uri.queryParameters;
                      final config = QuizConfig(
                        type: QuizType.fromName(q['type']),
                        region: WorldRegion.fromApi(q['region']),
                        questionCount: int.tryParse(q['count'] ?? '') ?? 10,
                      );
                      return BlocProvider(
                        create: (_) => sl<QuizCubit>()..start(config),
                        child: QuizPlayScreen(config: config),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          // 3 — Избранное
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.favorites,
                name: 'favorites',
                builder: (context, state) => const FavoritesScreen(),
                routes: [_detailRoute('favoriteDetail')],
              ),
            ],
          ),
          // 4 — Настройки
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'state-demo',
                    name: 'stateDemo',
                    builder: (context, state) => const StateDemoScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Карточка страны с параметром пути `:code` (вложена в несколько вкладок).
GoRoute _detailRoute(String name) => GoRoute(
      path: ':code',
      name: name,
      builder: (context, state) {
        final code = state.pathParameters['code']!.toUpperCase();
        return BlocProvider(
          create: (_) => sl<CountryDetailCubit>()..load(code),
          child: CountryDetailScreen(code: code),
        );
      },
    );

/// Поток состояний AuthCubit → Listenable: GoRouter пересчитывает
/// redirect при входе и выходе пользователя.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
