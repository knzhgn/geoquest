import 'package:flutter/material.dart';

import '../../core/widgets/flag_image.dart';
import '../../domain/entities/country.dart';

/// Общие «глупые» виджеты демо: ничего не знают о том,
/// где хранится состояние, — получают данные и колбэки параметрами.
class DemoCounterHeader extends StatelessWidget {
  const DemoCounterHeader({super.key, required this.count, required this.caption});

  final int count;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: theme.colorScheme.secondaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('♥ $count', style: theme.textTheme.headlineSmall),
          Text(caption, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class DemoCountryRow extends StatelessWidget {
  const DemoCountryRow({
    super.key,
    required this.country,
    required this.isFavorite,
    required this.onToggle,
  });

  final Country country;
  final bool isFavorite;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: FlagImage(url: country.flagUrl, width: 44),
      title: Text(country.nameRu),
      subtitle: Text(country.capital ?? ''),
      trailing: IconButton(
        icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
        color: isFavorite ? Theme.of(context).colorScheme.error : null,
        onPressed: onToggle,
      ),
    );
  }
}
