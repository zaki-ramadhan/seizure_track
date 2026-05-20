import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../services/device_notification_service.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../dashboard/dashboard_screen.dart';
import 'notification_history_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  static const routeName = '/notifications';

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<ReminderItem>> _notificationsFuture;
  bool _didLoadInitial = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadInitial) {
      return;
    }
    _didLoadInitial = true;
    _notificationsFuture = _loadMergedNotifications(markAsRead: true);
  }

  Future<List<ReminderItem>> _loadMergedNotifications({
    bool markAsRead = false,
  }) async {
    final content = AppContentScope.of(context);
    final session = AppSessionScope.of(context);
    await DeviceNotificationService.instance.refreshInAppNotificationHistory(
      session.currentUser,
    );
    final scheduleItems =
        (await LocalCacheService().getScheduleNotificationHistoryMaps())
            .map(ReminderItem.fromJson)
            .toList(growable: false);
    final merged = <ReminderItem>[
      ...scheduleItems,
      ...content.primaryReminders,
    ];
    final deduped = <String, ReminderItem>{};
    for (final item in merged) {
      if (item.id.trim().isEmpty) {
        continue;
      }
      deduped[item.id] = item;
    }
    final items = deduped.values.toList(growable: false);
    items.sort((a, b) {
      final right =
          DateTime.tryParse(b.createdAtIso) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final left =
          DateTime.tryParse(a.createdAtIso) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });
    if (markAsRead) {
      await LocalCacheService().markReminderIdsRead(
        items.map((item) => item.id).toList(growable: false),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);

    return AppShell(
      title: 'Notifikasi',
      showNotificationAction: false,
      bottomTab: AppBottomTab.notifications,
      fallbackRoute: DashboardScreen.routeName,
      child: FutureBuilder<List<ReminderItem>>(
        future: _notificationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final reminders = (snapshot.data ?? const <ReminderItem>[])
              .take(3)
              .toList(growable: false);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text(
                'Pengingat jadwal dan tips singkat untuk pemantauan kejang demam.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (session.activeChild != null) ...[const SizedBox(height: 6)],
              const SizedBox(height: 16),
              if (reminders.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: AppEmptyState(
                    message: 'Belum ada notifikasi jadwal atau tips terbaru.',
                    padding: EdgeInsets.zero,
                  ),
                )
              else
                ...reminders.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ReminderTile(item: item),
                  ),
                ),
              const SizedBox(height: 24),
              AppPrimaryButton(
                label: 'Lihat Semua Notifikasi',
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    NotificationHistoryScreen.routeName,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
