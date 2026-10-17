import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/strings.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/country_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/countries_page.dart';
import '../../domain/entities/country.dart';
import 'countries_bloc.dart';

/// Каталог стран: поиск, фильтр по регионам, бесконечная прокрутка.
/// На узком экране — список, на широком — сетка карточек.
class CountriesScreen extends StatefulWidget {
  const CountriesScreen({super.key});

  @override
  State<CountriesScreen> createState() => _CountriesScreenState();
}

class _CountriesScreenState extends State<CountriesScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  String? _languageCode;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // При смене языка пересортировываем список по новым названиям.
    final lang = context.s.languageCode;
    if (_languageCode != null && _languageCode != lang) {
      final bloc = context.read<CountriesBloc>();
      bloc.add(CountriesStarted(region: bloc.state.region, languageCode: lang));
    }
    _languageCode = lang;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    // Подгружаем заранее — за 300 px до конца списка.
    if (position.pixels >= position.maxScrollExtent - 300) {
      context.read<CountriesBloc>().add(const CountriesNextPageRequested());
    }
  }

  Future<void> _refresh() async {
    final bloc = context.read<CountriesBloc>()..add(const CountriesRefreshed());
    await bloc.stream.firstWhere((s) => s.status != CountriesStatus.loading);
  }

  void _open(Country country) => context.go(Routes.countryDetail(country.code));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.navCountries),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(120),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onChanged: (q) => context.read<CountriesBloc>().add(CountriesQueryChanged(q)),
                  decoration: InputDecoration(
                    hintText: s.searchHint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: ListenableBuilder(
                      listenable: _search,
                      builder: (context, _) => _search.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _search.clear();
                                context.read<CountriesBloc>().add(const CountriesQueryChanged(''));
                              },
                            ),
                    ),
                  ),
                ),
              ),
              const _RegionFilter(),
            ],
          ),
        ),
      ),
      body: BlocConsumer<CountriesBloc, CountriesState>(
        // Если первая страница не заполнила экран (широкий планшет),
        // прокрутки нет — сразу просим следующую страницу.
        listenWhen: (a, b) => a.items.length != b.items.length,
        listener: (context, state) => WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _onScroll();
        }),
        builder: (context, state) {
          switch (state.status) {
            case CountriesStatus.initial:
            case CountriesStatus.loading:
              return const LoadingView();
            case CountriesStatus.failure:
              return ErrorView(
                message: state.error ?? s.somethingWrong,
                onRetry: () => context.read<CountriesBloc>().add(const CountriesRefreshed()),
              );
            case CountriesStatus.success:
              return Column(
                children: [
                  if (state.fromCache) const OfflineBanner(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        s.foundCount(state.total),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _refresh,
                      child: state.isEmpty
                          ? ListView(
                              // ListView нужен, чтобы pull-to-refresh работал и на пустом экране.
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                const SizedBox(height: 80),
                                EmptyView(message: s.nothingFound),
                              ],
                            )
                          : _CountriesList(
                              state: state,
                              controller: _scroll,
                              onTap: _open,
                            ),
                    ),
                  ),
                ],
              );
          }
        },
      ),
    );
  }
}

class _RegionFilter extends StatelessWidget {
  const _RegionFilter();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final selected = context.select((CountriesBloc b) => b.state.region);
    void select(WorldRegion? r) =>
        context.read<CountriesBloc>().add(CountriesRegionChanged(r));

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(s.allRegions),
              selected: selected == null,
              onSelected: (_) => select(null),
            ),
          ),
          for (final region in WorldRegion.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(s.region(region)),
                selected: selected == region,
                onSelected: (_) => select(region),
              ),
            ),
        ],
      ),
    );
  }
}

/// Список (телефон) или сетка (планшет/альбомная ориентация).
/// Оба варианта — builder'ы: строятся только видимые элементы.
class _CountriesList extends StatelessWidget {
  const _CountriesList({required this.state, required this.controller, required this.onTap});

  final CountriesState state;
  final ScrollController controller;
  final ValueChanged<Country> onTap;

  @override
  Widget build(BuildContext context) {
    final itemCount = state.items.length + (state.hasMore ? 1 : 0);
    Widget loader() => const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < Breakpoints.medium) {
          return ListView.builder(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: itemCount,
            itemBuilder: (context, i) {
              if (i >= state.items.length) return loader();
              final country = state.items[i];
              return CountryTile(
                key: ValueKey(country.code),
                country: country,
                onTap: () => onTap(country),
              );
            },
          );
        }
        return GridView.builder(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemCount: itemCount,
          itemBuilder: (context, i) {
            if (i >= state.items.length) return loader();
            final country = state.items[i];
            return CountryCard(
              key: ValueKey(country.code),
              country: country,
              onTap: () => onTap(country),
            );
          },
        );
      },
    );
  }
}
