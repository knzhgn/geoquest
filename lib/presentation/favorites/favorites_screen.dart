import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/strings.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/country_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/country.dart';
import 'favorites_cubit.dart';

/// Избранные страны. Хранятся в Hive, поэтому работают без интернета.
/// Свайп влево — удалить (с возможностью отменить).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  void _remove(BuildContext context, Country country) {
    final cubit = context.read<FavoritesCubit>()..toggle(country);
    final s = context.sRead;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${country.displayName(s.languageCode)} — ${s.removeFromFavorites.toLowerCase()}'),
          action: SnackBarAction(
            label: s.languageCode == 'ru' ? 'Отменить' : 'Undo',
            onPressed: () => cubit.toggle(country),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(title: Text(s.navFavorites)),
      body: BlocBuilder<FavoritesCubit, List<Country>>(
        builder: (context, favorites) {
          if (favorites.isEmpty) {
            return EmptyView(message: s.favoritesEmpty, icon: Icons.favorite_border);
          }
          return ListView.builder(
            itemCount: favorites.length,
            itemBuilder: (context, i) {
              final country = favorites[i];
              return Dismissible(
                key: ValueKey(country.code),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: const Icon(Icons.delete_outline),
                ),
                onDismissed: (_) => _remove(context, country),
                child: CountryTile(
                  country: country,
                  onTap: () => context.go(Routes.favoriteDetail(country.code)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
