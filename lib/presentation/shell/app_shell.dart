import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/strings.dart';
import '../../core/theme/app_theme.dart';

/// Оболочка с вкладками.
///
/// * Телефон (ширина < 600) — NavigationBar снизу.
/// * Планшет / альбомная ориентация — NavigationRail слева,
///   при ширине ≥ 1000 — с подписями (extended).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelect(int index) => navigationShell.goBranch(
        index,
        // Повторный тап по активной вкладке возвращает к её началу.
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final destinations = [
      (Icons.explore_outlined, Icons.explore, s.navHome),
      (Icons.public_outlined, Icons.public, s.navCountries),
      (Icons.quiz_outlined, Icons.quiz, s.navQuiz),
      (Icons.favorite_border, Icons.favorite, s.navFavorites),
      (Icons.settings_outlined, Icons.settings, s.navSettings),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < Breakpoints.medium) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelect,
              destinations: [
                for (final (icon, selectedIcon, label) in destinations)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selectedIcon),
                    label: label,
                  ),
              ],
            ),
          );
        }

        final extended = width >= Breakpoints.expanded;
        return Scaffold(
          body: Row(
            children: [
              SafeArea(
                right: false,
                child: NavigationRail(
                  extended: extended,
                  labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onSelect,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Icon(Icons.travel_explore,
                        size: 32, color: Theme.of(context).colorScheme.primary),
                  ),
                  destinations: [
                    for (final (icon, selectedIcon, label) in destinations)
                      NavigationRailDestination(
                        icon: Icon(icon),
                        selectedIcon: Icon(selectedIcon),
                        label: Text(label),
                      ),
                  ],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: navigationShell),
            ],
          ),
        );
      },
    );
  }
}
