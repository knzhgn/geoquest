import 'package:flutter/material.dart';

import '../../data/datasources/local/sample_countries.dart';
import 'demo_widgets.dart';

/// Вариант 2 — InheritedWidget.
///
/// Состояние хранит [FavoritesScope] (StatefulWidget), а раздаёт его вниз
/// [_FavoritesInherited]. Любой потомок получает данные через
/// `FavoritesScope.of(context)` — параметры по цепочке передавать не нужно,
/// и перестраиваются только зависящие виджеты.
class FavoritesScope extends StatefulWidget {
  const FavoritesScope({super.key, required this.child});

  final Widget child;

  static FavoritesScopeState of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<_FavoritesInherited>();
    assert(inherited != null, 'FavoritesScope не найден выше по дереву');
    return inherited!.state;
  }

  @override
  State<FavoritesScope> createState() => FavoritesScopeState();
}

class FavoritesScopeState extends State<FavoritesScope> {
  Set<String> _favorites = {};

  Set<String> get favorites => _favorites;

  bool contains(String code) => _favorites.contains(code);

  void toggle(String code) => setState(() {
        // Новый Set, чтобы updateShouldNotify увидел изменение.
        _favorites = _favorites.contains(code)
            ? ({..._favorites}..remove(code))
            : {..._favorites, code};
      });

  @override
  Widget build(BuildContext context) =>
      _FavoritesInherited(state: this, favorites: _favorites, child: widget.child);
}

class _FavoritesInherited extends InheritedWidget {
  const _FavoritesInherited({
    required this.state,
    required this.favorites,
    required super.child,
  });

  final FavoritesScopeState state;
  final Set<String> favorites;

  @override
  bool updateShouldNotify(_FavoritesInherited old) => !identical(old.favorites, favorites);
}

class InheritedFavoritesDemo extends StatelessWidget {
  const InheritedFavoritesDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return const FavoritesScope(
      child: Column(
        children: [
          _Header(),
          Expanded(child: _List()),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => DemoCounterHeader(
        count: FavoritesScope.of(context).favorites.length,
        caption: 'InheritedWidget: шапка и список сами берут данные из контекста',
      );
}

class _List extends StatelessWidget {
  const _List();

  @override
  Widget build(BuildContext context) {
    final scope = FavoritesScope.of(context);
    return ListView(
      children: [
        for (final c in SampleCountries.all)
          DemoCountryRow(
            country: c,
            isFavorite: scope.contains(c.code),
            onToggle: () => scope.toggle(c.code),
          ),
      ],
    );
  }
}
