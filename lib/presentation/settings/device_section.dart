import 'package:flutter/material.dart';

import '../../core/crash/crash_reporter.dart';
import '../../core/localization/strings.dart';
import '../../domain/repositories/device_repository.dart';

/// «Устройство» в настройках: данные из собственного MethodChannel (неделя 11).
class DeviceInfoSection extends StatefulWidget {
  const DeviceInfoSection({super.key, required this.device});

  final DeviceRepository device;

  @override
  State<DeviceInfoSection> createState() => _DeviceInfoSectionState();
}

class _DeviceInfoSectionState extends State<DeviceInfoSection> {
  late Future<DeviceInfo?> _info = widget.device.getDeviceInfo();

  void _reload() => setState(() => _info = widget.device.getDeviceInfo());

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return FutureBuilder<DeviceInfo?>(
      future: _info,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const ListTile(
            leading: Icon(Icons.smartphone),
            title: LinearProgressIndicator(),
          );
        }
        final info = snapshot.data;
        if (info == null) {
          return ListTile(
            leading: const Icon(Icons.smartphone),
            title: Text(s.deviceUnavailable),
          );
        }
        final battery = info.batteryLevel == null
            ? '—'
            : '${info.batteryLevel}%${info.isCharging == true ? ' · ${s.charging}' : ''}';
        return Column(
          children: [
            ListTile(
              key: const Key('device_info'),
              leading: const Icon(Icons.smartphone),
              title: Text(info.displayName),
              subtitle: Text(s.androidVersion(info.osVersion, info.sdkInt)),
            ),
            ListTile(
              key: const Key('device_battery'),
              leading: Icon(_batteryIcon(info.batteryLevel, info.isCharging)),
              title: Text(s.battery),
              subtitle: Text(battery),
              trailing: IconButton(
                tooltip: s.retry,
                icon: const Icon(Icons.refresh),
                onPressed: _reload,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.vibration),
              title: Text(s.testVibration),
              onTap: () => widget.device.vibrate(const Duration(milliseconds: 300)),
            ),
          ],
        );
      },
    );
  }

  static IconData _batteryIcon(int? level, bool? charging) {
    if (charging == true) return Icons.battery_charging_full;
    if (level == null) return Icons.battery_unknown;
    if (level >= 80) return Icons.battery_full;
    if (level >= 50) return Icons.battery_5_bar;
    if (level >= 20) return Icons.battery_3_bar;
    return Icons.battery_alert;
  }
}

/// «Диагностика»: проверка Crashlytics (неделя 14).
class CrashlyticsSection extends StatelessWidget {
  const CrashlyticsSection({super.key, required this.reporter});

  final CrashReporter reporter;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (!reporter.enabled) {
      return ListTile(
        leading: const Icon(Icons.bug_report_outlined),
        title: Text(s.crashlyticsOff),
      );
    }
    return Column(
      children: [
        ListTile(
          key: const Key('crashlytics_test'),
          leading: const Icon(Icons.bug_report_outlined),
          title: Text(s.crashlyticsTest),
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await reporter.recordTestError();
            messenger.showSnackBar(SnackBar(content: Text(s.crashlyticsSent)));
          },
        ),
        ListTile(
          leading: Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error),
          title: Text(s.crashlyticsCrash),
          subtitle: Text(s.crashlyticsCrashHint),
          onTap: reporter.crash,
        ),
      ],
    );
  }
}
