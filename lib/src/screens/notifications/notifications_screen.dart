import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../services/device_notification_service.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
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
    final items = await DeviceNotificationService.instance
        .loadMergedInAppNotifications(
          user: session.currentUser,
          tipReminders: content.primaryReminders,
        );
    if (markAsRead && items.isNotEmpty) {
      await LocalCacheService().markReminderIdsRead(
        items.map((item) => item.id).toList(growable: false),
      );
    }
    return items;
  }

  Future<void> _openHistory() async {
    await Navigator.pushNamed(
      context,
      NotificationHistoryScreen.routeName,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _notificationsFuture = _loadMergedNotifications(markAsRead: true);
    });
  }

  Future<void> _clearVisibleNotifications() async {
    final reminders = await _loadMergedNotifications();
    if (reminders.isEmpty || !mounted) {
      return;
    }
    await LocalCacheService().dismissReminderIds(
      reminders.map((item) => item.id).toList(growable: false),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _notificationsFuture = _loadMergedNotifications(markAsRead: true);
    });
    await AppFeedback.success(context, 'Notifikasi berhasil dibersihkan.');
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
              if (reminders.isNotEmpty) ...[
                const SizedBox(height: 4),
                AppSecondaryButton(
                  label: 'Bersihkan Notifikasi',
                  icon: Icons.delete_sweep_rounded,
                  onPressed: _clearVisibleNotifications,
                  foregroundColor: AppColors.textPrimary,
                ),
                const SizedBox(height: 24),
              ],
              AppPrimaryButton(
                label: 'Lihat Semua Notifikasi',
                onPressed: _openHistory,
              ),
            ],
          );
        },
      ),
    );
  }
}
