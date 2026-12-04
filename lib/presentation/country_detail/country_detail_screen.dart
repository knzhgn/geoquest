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
import '../../domain/entities/country.dart';
import 'country_detail_cubit.dart';

/// Карточка страны. Портрет — флаг сверху и факты под ним;
/// альбомная ориентация / планшет — флаг слева, факты справа.
class CountryDetailScreen extends StatelessWidget {
  const CountryDetailScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return BlocBuilder<CountryDetailCubit, CountryDetailState>(
      builder: (context, state) {
        final title = switch (state) {
          CountryDetailLoaded(:final country) => country.displayName(s.languageCode),
          _ => code,
        };
        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              if (state is CountryDetailLoaded && state.country.latitude != null)
                IconButton(
                  key: const Key('detail_show_on_map'),
                  tooltip: s.showOnMap,
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () => context.push(Routes.mapFocused(state.country.code)),
                ),
              if (state is CountryDetailLoaded)
                IconButton(
                  tooltip: state.isFavorite ? s.removeFromFavorites : s.addToFavorites,
                  icon: Icon(state.isFavorite ? Icons.favorite : Icons.favorite_border),
                  color: state.isFavorite ? Theme.of(context).colorScheme.error : null,
                  onPressed: () => context.read<CountryDetailCubit>().toggleFavorite(),
                ),
            ],
          ),
          body: switch (state) {
            CountryDetailLoading() => const LoadingView(),
            CountryDetailError(:final message) => ErrorView(
                message: message,
                onRetry: () => context.read<CountryDetailCubit>().load(code),
              ),
            CountryDetailLoaded() => _Content(state: state),
          },
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state});

  final CountryDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    final country = state.country;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= Breakpoints.medium;
        final flag = Hero(
          tag: 'flag-${country.code}',
          child: FlagImage(
            url: country.flagUrl,
            width: wide ? constraints.maxWidth * 0.4 : constraints.maxWidth - 32,
            borderRadius: 12,
            fit: BoxFit.contain,
            semanticLabel: country.flagDescription,
          ),
        );
        final facts = _Facts(country: country, neighbours: state.neighbours);

        if (wide) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                flag,
                const SizedBox(width: 24),
                Expanded(child: facts),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [flag, const SizedBox(height: 16), facts],
        );
      },
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.country, required this.neighbours});

  final Country country;
  final List<Country> neighbours;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final lang = s.languageCode;

    final rows = <(IconData, String, String)>[
      (Icons.account_balance, s.capital, country.capital ?? s.noCapital),
      (
        Icons.map_outlined,
        s.regionLabel,
        [s.regionName(country.region), ?country.subregion].join(' · '),
      ),
      (Icons.groups_outlined, s.population, Formatters.grouped(country.population)),
      if (country.area != null)
        (Icons.straighten, s.area, '${Formatters.grouped(country.area!)} ${s.kmSquared}'),
      if (country.density != null)
        (Icons.density_medium, s.density, '${country.density!.toStringAsFixed(1)} ${s.perKm}'),
      if (country.languages.isNotEmpty)
        (Icons.translate, s.languages, country.languages.join(', ')),
      if (country.currencies.isNotEmpty)
        (Icons.payments_outlined, s.currencies, country.currencies.join('\n')),
      if (country.timezones.isNotEmpty)
        (Icons.schedule, s.timezones, country.timezones.join(', ')),
      if (country.latitude != null && country.longitude != null)
        (
          Icons.my_location,
          s.coordinates,
          '${Formatters.coordinate(country.latitude!, isLatitude: true)}, '
              '${Formatters.coordinate(country.longitude!, isLatitude: false)}',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(country.officialName, style: theme.textTheme.titleMedium),
        if (lang == 'ru' && country.nameRu != country.nameEn)
          Text(country.nameEn, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final (icon, label, value) in rows)
                ListTile(
                  leading: Icon(icon),
                  title: Text(label, style: theme.textTheme.labelMedium),
                  subtitle: Text(value, style: theme.textTheme.bodyLarge),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(s.neighbours, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (neighbours.isEmpty)
          Text(s.noNeighbours)
        else
          Card(
            child: Column(
              children: [
                for (final n in neighbours)
                  CountryTile(
                    country: n,
                    hero: false,
                    onTap: () => _openNeighbour(context, n.code),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// Соседа открываем в той же вкладке, где находимся:
  /// /countries/KAZ → /countries/RUS, /favorites/KAZ → /favorites/RUS.
  void _openNeighbour(BuildContext context, String code) {
    final path = GoRouterState.of(context).uri.path;
    final base = path.substring(0, path.lastIndexOf('/'));
    context.push('$base/$code');
  }
}
