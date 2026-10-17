import 'package:flutter/material.dart';

import '../../domain/entities/country.dart';
import '../localization/strings.dart';
import '../utils/formatters.dart';
import 'flag_image.dart';

/// Строка страны для списков (телефон).
class CountryTile extends StatelessWidget {
  const CountryTile({
    super.key,
    required this.country,
    this.onTap,
    this.trailing,
    this.hero = true,
  });

  final Country country;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Анимация флага при переходе в карточку страны.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final capital = country.capital ?? s.noCapital;
    return ListTile(
      onTap: onTap,
      leading: hero
          ? Hero(
              tag: 'flag-${country.code}',
              child: FlagImage(url: country.flagUrl, width: 52),
            )
          : FlagImage(url: country.flagUrl, width: 52),
      title: Text(country.displayName(s.languageCode)),
      subtitle: Text(
        '$capital · ${Formatters.compact(country.population, languageCode: s.languageCode)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right),
    );
  }
}

/// Карточка страны для сетки (планшет, альбомная ориентация).
class CountryCard extends StatelessWidget {
  const CountryCard({super.key, required this.country, this.onTap});

  final Country country;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Hero(
                tag: 'flag-${country.code}',
                child: LayoutBuilder(
                  builder: (context, constraints) => FlagImage(
                    url: country.flagUrl,
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                    borderRadius: 0,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    country.displayName(s.languageCode),
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    country.capital ?? s.noCapital,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Небольшая плитка «значение + подпись» (статистика, факты).
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, this.icon});

  final String value;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) Icon(icon, color: theme.colorScheme.primary),
            if (icon != null) const SizedBox(height: 8),
            Text(value, style: theme.textTheme.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(label, style: theme.textTheme.bodySmall, maxLines: 2),
          ],
        ),
      ),
    );
  }
}
