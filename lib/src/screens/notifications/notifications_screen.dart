import 'package:flutter/material.dart';

import '../../services/local_cache_service.dart';
import '../../state/app_content_controller.dart';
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
  bool _didMarkRead = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didMarkRead) {
      return;
    }
    _didMarkRead = true;
    final content = AppContentScope.of(context);
    final reminderIds = content.primaryReminders
        .map((item) => item.id)
        .toList(growable: false);
    LocalCacheService().markReminderIdsRead(reminderIds);
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final reminders = content.primaryReminders.take(3).toList();

    return AppShell(
      title: 'Notifikasi',
      showNotificationAction: false,
      bottomTab: AppBottomTab.notifications,
      fallbackRoute: DashboardScreen.routeName,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            'Pengingat dan informasi untuk pemantauan kejang demam.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (reminders.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 20),
              child: AppEmptyState(
                message: 'Belum ada notifikasi kejang demam.',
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
              Navigator.pushNamed(context, NotificationHistoryScreen.routeName);
            },
          ),
        ],
      ),
    );
  }
}
