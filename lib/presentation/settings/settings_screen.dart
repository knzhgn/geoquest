import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/crash/crash_reporter.dart';
import '../../core/di/injector.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/flag_image.dart';
import '../../data/services/push_notification_service.dart';
import '../../core/router/routes.dart';
import '../../domain/repositories/device_repository.dart';
import '../auth/auth_cubit.dart';
import 'device_section.dart';
import 'settings_provider.dart';

/// Настройки: тема, язык, длина викторины, аккаунт.
/// Все значения сохраняются в SharedPreferences и переживают перезапуск.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final settings = context.watch<SettingsProvider>();
    final user = context.select((AuthCubit c) => c.state.user);
    final theme = Theme.of(context);

    Widget section(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(s.navSettings)),
      body: ListView(
        children: [
          section(s.theme),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto),
                  label: Text(s.themeSystem),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode),
                  label: Text(s.themeLight),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode),
                  label: Text(s.themeDark),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (v) => settings.setThemeMode(v.first),
            ),
          ),
          section(s.language),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ru', label: Text('Русский')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {settings.languageCode},
              onSelectionChanged: (v) => settings.setLanguage(v.first),
            ),
          ),
          section(s.quizLength),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              segments: [
                for (final n in SettingsProvider.supportedQuizLengths)
                  ButtonSegment(value: n, label: Text('$n')),
              ],
              selected: {settings.quizLength},
              onSelectionChanged: (v) => settings.setQuizLength(v.first),
            ),
          ),
          section(s.account),
          if (user != null)
            ListTile(
              leading: CircleAvatar(
                child: Text(user.name.isEmpty ? '?' : user.name[0].toUpperCase()),
              ),
              title: Text(user.name),
              subtitle: Text(user.email),
            ),
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text(s.signOut, style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => context.read<AuthCubit>().signOut(),
          ),
          section(s.cloudSync),
          ListTile(
            leading: Icon(
              sl<CloudStatus>().enabled ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
            ),
            title: Text(sl<CloudStatus>().enabled ? s.cloudOn : s.cloudOff),
          ),
          if (sl.isRegistered<PushNotificationService>())
            ValueListenableBuilder<String?>(
              valueListenable: sl<PushNotificationService>().token,
              builder: (context, token, _) => ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(s.pushToken),
                subtitle: Text(
                  token ?? '—',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.copy),
                onTap: token == null
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: token));
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(s.copied)));
                      },
              ),
            ),
          section(s.device),
          DeviceInfoSection(device: sl<DeviceRepository>()),
          section(s.diagnostics),
          CrashlyticsSection(reporter: sl<CrashReporter>()),
          // Неделя 10: профиль DevTools «до/после» в одной сборке.
          ValueListenableBuilder<bool>(
            valueListenable: ImagePerformance.optimized,
            builder: (context, optimized, _) => SwitchListTile(
              key: const Key('perf_images_switch'),
              secondary: const Icon(Icons.speed),
              title: Text(s.optimizeImages),
              subtitle: Text(s.optimizeImagesHint),
              value: optimized,
              onChanged: (v) {
                ImagePerformance.optimized.value = v;
                // Сбрасываем кэш декодированных картинок, чтобы замер был честным.
                PaintingBinding.instance.imageCache
                  ..clear()
                  ..clearLiveImages();
              },
            ),
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: Text(s.stateDemo),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(Routes.stateDemo),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(s.about),
            subtitle: Text(s.aboutText),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
