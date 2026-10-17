import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/datasources/local/sample_countries.dart';
import 'demo_widgets.dart';

/// Вариант 3 — Provider.
///
/// Логика вынесена в отдельный класс [DemoFavoritesNotifier] (ChangeNotifier),
/// который не зависит от виджетов и легко тестируется. Provider — это
/// удобная обёртка над InheritedWidget: без ручного кода `of(context)`.
class DemoFavoritesNotifier extends ChangeNotifier {
  final Set<String> _favorites = {};

  int get count => _favorites.length;

  bool contains(String code) => _favorites.contains(code);

  void toggle(String code) {
    if (!_favorites.remove(code)) _favorites.add(code);
    notifyListeners();
  }
}

class ProviderFavoritesDemo extends StatelessWidget {
  const ProviderFavoritesDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DemoFavoritesNotifier(),
      child: Column(
        children: [
          // select: шапка перестраивается только при изменении count.
          Builder(
            builder: (context) => DemoCounterHeader(
              count: context.select((DemoFavoritesNotifier n) => n.count),
              caption: 'Provider: логика в ChangeNotifier, виджеты подписаны через watch/select',
            ),
          ),
          Expanded(
            child: Consumer<DemoFavoritesNotifier>(
              builder: (context, notifier, _) => ListView(
                children: [
                  for (final c in SampleCountries.all)
                    DemoCountryRow(
                      country: c,
                      isFavorite: notifier.contains(c.code),
                      onToggle: () => notifier.toggle(c.code),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
