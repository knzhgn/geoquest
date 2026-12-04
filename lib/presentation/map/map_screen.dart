import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/localization/strings.dart';
import '../../core/router/routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/flag_image.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/country.dart';
import 'map_cubit.dart';
import 'map_styles.dart';

/// Карта мира (неделя 9): маркер на каждую страну, «где я?»,
/// карточка выбранной страны.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return BlocBuilder<MapCubit, MapState>(
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(s.worldMap)),
        body: switch (state.status) {
          MapStatus.loading => const LoadingView(),
          MapStatus.failure => ErrorView(
              message: state.error ?? s.somethingWrong,
              onRetry: () => context.read<MapCubit>().load(),
            ),
          MapStatus.ready => const _MapBody(),
        },
        floatingActionButton: state.status == MapStatus.ready ? const _LocateButton() : null,
      ),
    );
  }
}

class _MapBody extends StatefulWidget {
  const _MapBody();

  @override
  State<_MapBody> createState() => _MapBodyState();
}

class _MapBodyState extends State<_MapBody> {
  GoogleMapController? _controller;

  /// Маркеры зависят только от списка стран и языка — строим их один раз,
  /// а не на каждое изменение состояния (неделя 10: меньше лишней работы).
  Set<Marker>? _markers;
  List<Country>? _markersFor;
  String? _markersLang;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Set<Marker> _buildMarkers(List<Country> countries, Strings s) {
    if (identical(countries, _markersFor) && _markersLang == s.languageCode) {
      return _markers!;
    }
    final cubit = context.read<MapCubit>();
    _markersFor = countries;
    _markersLang = s.languageCode;
    return _markers = {
      for (final c in countries)
        Marker(
          markerId: MarkerId(c.code),
          position: LatLng(c.latitude!, c.longitude!),
          infoWindow: InfoWindow(
            title: c.displayName(s.languageCode),
            snippet: c.capital,
          ),
          onTap: () => cubit.select(c),
        ),
    };
  }

  Future<void> _moveTo(Country country, {double zoom = 4}) async {
    await _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(country.latitude!, country.longitude!), zoom),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<MapCubit, MapState>(
      listenWhen: (a, b) => a.selected != b.selected || a.userLocation != b.userLocation,
      listener: (context, state) {
        final selected = state.selected;
        if (selected != null) {
          _moveTo(selected);
          _controller?.showMarkerInfoWindow(MarkerId(selected.code));
        }
      },
      builder: (context, state) {
        final initial = state.selected;
        return Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: initial == null
                    ? const LatLng(30, 40)
                    : LatLng(initial.latitude!, initial.longitude!),
                zoom: initial == null ? 1.5 : 4,
              ),
              style: dark ? MapStyles.dark : null,
              markers: _buildMarkers(state.countries, s),
              // Синяя точка «я здесь» — только когда разрешение уже выдано.
              myLocationEnabled: state.locationStatus == LocationStatus.found,
              myLocationButtonEnabled: false,
              mapToolbarEnabled: false,
              zoomControlsEnabled: false,
              onTap: (_) => context.read<MapCubit>().select(null),
              onMapCreated: (controller) {
                _controller = controller;
                if (initial != null) controller.showMarkerInfoWindow(MarkerId(initial.code));
              },
            ),
            Positioned(
              left: 12,
              right: 12,
              top: 12,
              child: LocationNotice(
                status: state.locationStatus,
                onOpenSettings: () => context.read<MapCubit>().openSettings(),
                onRetry: () => context.read<MapCubit>().locateMe(),
              ),
            ),
            if (state.selected != null)
              Positioned(
                left: 12,
                right: 88, // место для кнопки «где я?»
                bottom: 16,
                child: SelectedCountryCard(
                  country: state.selected!,
                  distanceKm: _distanceTo(state, state.selected!),
                  onOpen: () => context.go(Routes.countryDetail(state.selected!.code)),
                ),
              ),
          ],
        );
      },
    );
  }

  double? _distanceTo(MapState state, Country country) {
    for (final n in state.nearby) {
      if (n.country.code == country.code) return n.distanceKm;
    }
    return null;
  }
}

class _LocateButton extends StatelessWidget {
  const _LocateButton();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final locating = context.select((MapCubit c) => c.state.locationStatus == LocationStatus.locating);
    return FloatingActionButton(
      key: const Key('map_locate'),
      tooltip: s.whereAmI,
      onPressed: locating ? null : () => context.read<MapCubit>().locateMe(),
      child: locating
          ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3))
          : const Icon(Icons.my_location),
    );
  }
}

/// Подсказка, если геопозицию получить не удалось: что случилось и что делать.
class LocationNotice extends StatelessWidget {
  const LocationNotice({
    super.key,
    required this.status,
    required this.onOpenSettings,
    required this.onRetry,
  });

  final LocationStatus status;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final (String text, String action, VoidCallback onAction)? notice = switch (status) {
      LocationStatus.denied => (s.locationDenied, s.retry, onRetry),
      LocationStatus.deniedForever => (s.locationDeniedForever, s.openSettings, onOpenSettings),
      LocationStatus.serviceDisabled => (s.locationServiceOff, s.openSettings, onOpenSettings),
      LocationStatus.unavailable => (s.locationUnavailable, s.retry, onRetry),
      _ => null,
    };
    if (notice == null) return const SizedBox.shrink();
    final (text, action, onAction) = notice;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      key: const Key('location_notice'),
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.location_off_outlined, color: scheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: TextStyle(color: scheme.onErrorContainer))),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}

/// Карточка выбранной на карте страны.
class SelectedCountryCard extends StatelessWidget {
  const SelectedCountryCard({
    super.key,
    required this.country,
    required this.onOpen,
    this.distanceKm,
  });

  final Country country;
  final double? distanceKm;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    return Card(
      key: const Key('map_selected_card'),
      elevation: 4,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              FlagImage(url: country.flagUrl, width: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      country.displayName(s.languageCode),
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${s.capital}: ${country.capital ?? s.noCapital}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (distanceKm != null)
                      Text(
                        s.distanceFromYou(Formatters.grouped(distanceKm!.round())),
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
