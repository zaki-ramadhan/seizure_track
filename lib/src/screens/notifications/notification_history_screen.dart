import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';

class NotificationHistoryScreen extends StatelessWidget {
  const NotificationHistoryScreen({super.key});

  static const routeName = '/notifications/history';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final diseaseId =
        ModalRoute.of(context)?.settings.arguments as String? ??
        content.diseases.first.id;
    final disease = content.diseaseById(diseaseId);
    final reminders = content.remindersForDisease(diseaseId);
    return AppShell(
      title: 'Semua Notifikasi',
      showNotificationAction: false,
      fallbackRoute: '/notifications',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          DiseaseLabelChip(label: disease.name),
          const SizedBox(height: 12),
          if (reminders.isEmpty)
            AppEmptyState(
              message: 'Belum ada riwayat notifikasi untuk ${disease.name}.',
              padding: EdgeInsets.zero,
            ),
          for (var index = 0; index < reminders.length; index++) ...[
            ReminderTile(item: reminders[index]),
            if (index != reminders.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
