import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/di/injector.dart';
import 'core/router/app_router.dart';
import 'core/router/routes.dart';
import 'core/theme/app_theme.dart';
import 'data/services/push_notification_service.dart';
import 'presentation/auth/auth_cubit.dart';
import 'presentation/favorites/favorites_cubit.dart';
import 'presentation/settings/settings_provider.dart';

/// Корневой виджет: глобальные провайдеры, темы, роутер и push.
class GeoQuestApp extends StatefulWidget {
  const GeoQuestApp({super.key});

  @override
  State<GeoQuestApp> createState() => _GeoQuestAppState();
}

class _GeoQuestAppState extends State<GeoQuestApp> {
  late final GoRouter _router = createRouter(sl<AuthCubit>());
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _subscriptions = <StreamSubscription<PushMessage>>[];

  @override
  void initState() {
    super.initState();
    if (sl.isRegistered<PushNotificationService>()) {
      final push = sl<PushNotificationService>();
      _subscriptions
        ..add(push.foregroundMessages.listen(_showInApp))
        ..add(push.openedMessages.listen(_open));
    }
  }

  /// Нажали на уведомление — открываем страну из data['country'].
  void _open(PushMessage message) {
    final code = message.countryCode;
    if (code != null) _router.go(Routes.countryDetail(code));
  }

  /// Приложение открыто — система уведомление не покажет, показываем сами.
  void _showInApp(PushMessage message) {
    final s = sl<SettingsProvider>().strings;
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
        content: Text(
          message.body.isEmpty ? message.title : '${message.title}\n${message.body}',
        ),
        action: message.countryCode == null
            ? null
            : SnackBarAction(label: s.open, onPressed: () => _open(message)),
      ),
    );
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provider — простое состояние (настройки).
        ChangeNotifierProvider<SettingsProvider>.value(value: sl<SettingsProvider>()),
        // BLoC — основная логика, общие для всех экранов Cubit'ы.
        BlocProvider<AuthCubit>.value(value: sl<AuthCubit>()),
        BlocProvider<FavoritesCubit>.value(value: sl<FavoritesCubit>()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) => MaterialApp.router(
          title: 'GeoQuest',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
