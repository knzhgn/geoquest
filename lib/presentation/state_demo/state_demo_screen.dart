import 'package:flutter/material.dart';

import '../../core/localization/strings.dart';
import 'favorites_inherited.dart';
import 'favorites_provider.dart';
import 'favorites_set_state.dart';

/// Неделя 3: одна и та же функция «избранное» в трёх вариантах —
/// setState, InheritedWidget и Provider. Сравнение подходов — в README.
class StateDemoScreen extends StatelessWidget {
  const StateDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.s.stateDemo, maxLines: 2),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'setState'),
              Tab(text: 'InheritedWidget'),
              Tab(text: 'Provider'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            SetStateFavoritesDemo(),
            InheritedFavoritesDemo(),
            ProviderFavoritesDemo(),
          ],
        ),
      ),
    );
  }
}
