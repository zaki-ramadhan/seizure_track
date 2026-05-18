import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';

class NotificationHistoryScreen extends StatelessWidget {
  const NotificationHistoryScreen({super.key});

  static const routeName = '/notifications/history';

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Semua Notifikasi',
      showNotificationAction: false,
      fallbackRoute: '/notifications',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: const [
          ReminderTile(item: _ReminderData.obat),
          SizedBox(height: 12),
          ReminderTile(item: _ReminderData.kontrol),
          SizedBox(height: 12),
          ReminderTile(item: _ReminderData.tips),
          SizedBox(height: 12),
          ReminderTile(item: _ReminderData.observasi),
        ],
      ),
    );
  }
}

class _ReminderData {
  const _ReminderData._();

  static const obat = ReminderItem(
    title: 'Obat Penurun Panas',
    description: 'Paracetamol sesuai arahan dokter.',
    timeLabel: 'Jam 10:00',
    statusLabel: 'Sudah',
    icon: Icons.medication_liquid_outlined,
  );

  static const kontrol = ReminderItem(
    title: 'Kontrol ke Dokter',
    description: 'Jadwal kontrol rutin dan evaluasi gejala.',
    timeLabel: '15 Mei 2026',
    statusLabel: 'Belum',
    icon: Icons.calendar_month_outlined,
  );

  static const tips = ReminderItem(
    title: 'Tips Harian',
    description: 'Pastikan anak cukup minum dan beristirahat.',
    timeLabel: 'Baca sekarang',
    statusLabel: 'Info',
    icon: Icons.water_drop_outlined,
  );

  static const observasi = ReminderItem(
    title: 'Observasi Suhu Tubuh',
    description: 'Catat suhu tubuh anak setelah minum obat.',
    timeLabel: 'Jam 14:00',
    statusLabel: 'Belum',
    icon: Icons.thermostat_auto_outlined,
  );
}
