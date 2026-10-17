import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/strings.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/country_widgets.dart';
import '../../core/widgets/flag_image.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/countries_page.dart';
import '../../domain/entities/country.dart';
import '../../domain/entities/quiz.dart';
import '../auth/auth_cubit.dart';
import '../settings/settings_provider.dart';
import 'home_cubit.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final userName = context.select((AuthCubit c) => c.state.user?.name ?? '');

    return Scaffold(
      appBar: AppBar(title: Text(s.hello(userName))),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state.status == HomeStatus.loading) return const LoadingView();

          return RefreshIndicator(
            onRefresh: () => context.read<HomeCubit>().load(forceRefresh: true),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= Breakpoints.medium;
                final dayCard = state.countryOfTheDay == null
                    ? ErrorView(
                        message: state.error ?? s.somethingWrong,
                        onRetry: () => context.read<HomeCubit>().load(forceRefresh: true),
                      )
                    : _CountryOfTheDayCard(country: state.countryOfTheDay!);

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (state.fromCache) ...[
                      const ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        child: OfflineBanner(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // На широком экране «страна дня» и викторина стоят рядом.
                    if (wide)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 3, child: dayCard),
                            const SizedBox(width: 12),
                            const Expanded(flex: 2, child: _QuickQuizCard()),
                          ],
                        ),
                      )
                    else ...[
                      dayCard,
                      const SizedBox(height: 12),
                      const _QuickQuizCard(),
                    ],
                    const SizedBox(height: 12),
                    _StatsRow(state: state),
                    const SizedBox(height: 24),
                    Text(s.exploreRegions, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    const _RegionsGrid(),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _CountryOfTheDayCard extends StatelessWidget {
  const _CountryOfTheDayCard({required this.country});

  final Country country;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: () => context.go(Routes.countryDetail(country.code)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              FlagImage(url: country.flagUrl, width: 110),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.countryOfTheDay.toUpperCase(),
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: theme.colorScheme.primary, letterSpacing: 1.2)),
                    const SizedBox(height: 4),
                    Text(country.displayName(s.languageCode), style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('${s.capital}: ${country.capital ?? s.noCapital}'),
                    Text('${s.population}: ${Formatters.compact(country.population, languageCode: s.languageCode)}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickQuizCard extends StatelessWidget {
  const _QuickQuizCard();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final length = context.select((SettingsProvider p) => p.quizLength);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: InkWell(
        onTap: () => context.push(Routes.quizPlay(QuizConfig(questionCount: length))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.flag_circle, size: 48, color: theme.colorScheme.onPrimaryContainer),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(s.quickQuiz,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                    Text(s.quickQuizHint,
                        style: TextStyle(color: theme.colorScheme.onPrimaryContainer)),
                  ],
                ),
              ),
              Icon(Icons.play_arrow_rounded, color: theme.colorScheme.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: StatTile(
            icon: Icons.public,
            value: '${state.totalCountries}',
            label: s.statCountries,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: StatTile(
            icon: Icons.favorite,
            value: '${state.favoritesCount}',
            label: s.statFavorites,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: StatTile(
            icon: Icons.emoji_events,
            value: state.bestPercent == null ? '—' : '${state.bestPercent}%',
            label: s.statBest,
          ),
        ),
      ],
    );
  }
}

class _RegionsGrid extends StatelessWidget {
  const _RegionsGrid();

  static const _icons = {
    WorldRegion.africa: Icons.wb_sunny_outlined,
    WorldRegion.americas: Icons.landscape_outlined,
    WorldRegion.asia: Icons.temple_buddhist_outlined,
    WorldRegion.europe: Icons.castle_outlined,
    WorldRegion.oceania: Icons.sailing_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final region in WorldRegion.values)
          ActionChip(
            avatar: Icon(_icons[region]),
            label: Text(s.region(region)),
            onPressed: () => context.go(Routes.countriesInRegion(region.apiName)),
          ),
      ],
    );
  }
}
