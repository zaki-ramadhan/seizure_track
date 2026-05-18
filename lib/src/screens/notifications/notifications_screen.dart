import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/content_cards.dart';
import '../dashboard/dashboard_screen.dart';
import 'notification_history_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const routeName = '/notifications';

  @override
  Widget build(BuildContext context) {
    const reminders = <ReminderItem>[
      ReminderItem(
        title: 'Obat Penurun Panas',
        description: 'Paracetamol sesuai arahan dokter.',
        timeLabel: 'Jam 10:00',
        statusLabel: 'Sudah',
        icon: Icons.medication_liquid_outlined,
      ),
      ReminderItem(
        title: 'Kontrol ke Dokter',
        description: 'Jadwal kontrol rutin dan evaluasi gejala.',
        timeLabel: '15 Mei 2026',
        statusLabel: 'Belum',
        icon: Icons.calendar_month_outlined,
      ),
      ReminderItem(
        title: 'Tips Harian',
        description: 'Pastikan anak cukup minum dan beristirahat.',
        timeLabel: 'Baca sekarang',
        statusLabel: 'Info',
        icon: Icons.water_drop_outlined,
      ),
    ];

    return AppShell(
      title: 'Notifikasi',
      showNotificationAction: false,
      bottomTab: AppBottomTab.notifications,
      fallbackRoute: DashboardScreen.routeName,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            'Pengingat',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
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
