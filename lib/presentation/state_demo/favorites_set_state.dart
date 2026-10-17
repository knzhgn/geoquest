import 'package:flutter/material.dart';

import '../../data/datasources/local/sample_countries.dart';
import 'demo_widgets.dart';

/// Вариант 1 — setState.
///
/// Состояние живёт в State одного виджета. Чтобы счётчик в шапке и
/// сердечки в списке были согласованы, обоим приходится передавать
/// данные и колбэки параметрами вниз по дереву.
class SetStateFavoritesDemo extends StatefulWidget {
  const SetStateFavoritesDemo({super.key});

  @override
  State<SetStateFavoritesDemo> createState() => _SetStateFavoritesDemoState();
}

class _SetStateFavoritesDemoState extends State<SetStateFavoritesDemo> {
  final Set<String> _favorites = {};

  void _toggle(String code) => setState(() {
        if (!_favorites.remove(code)) _favorites.add(code);
      });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DemoCounterHeader(
          count: _favorites.length,
          caption: 'setState: при каждом нажатии перестраивается весь этот экран',
        ),
        Expanded(
          child: ListView(
            children: [
              for (final c in SampleCountries.all)
                DemoCountryRow(
                  country: c,
                  isFavorite: _favorites.contains(c.code),
                  onToggle: () => _toggle(c.code),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
