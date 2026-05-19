import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/content_cards.dart';
import 'admin_diseases_screen.dart';
import 'admin_guides_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_topics_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  static const routeName = '/admin';

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final topics = content.educationTopics;
    final guides = content.guideSteps;
    final reminders = content.reminders;

    return AdminShell(
      title: 'Beranda Admin',
      bottomTab: AdminBottomTab.dashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _AdminWelcomeCard(
            topicCount: topics.length,
            guideCount: guides.length,
            reminderCount: reminders.length,
          ),
          const SizedBox(height: 16),
          AppPrimaryButton(
            label: 'Atur Materi Edukasi',
            icon: Icons.auto_stories_rounded,
            backgroundColor: AppColors.adminPrimary,
            onPressed: () {
              Navigator.pushReplacementNamed(context, AdminTopicsScreen.routeName);
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Ringkasan Hari Ini',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  value: '${topics.length}',
                  label: 'Materi edukasi',
                  note: 'Siap ditampilkan',
                  icon: Icons.menu_book_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  value: '${guides.length}',
                  label: 'Langkah panduan',
                  note: 'Urutan aktif',
                  icon: Icons.format_list_numbered_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _WideSummaryCard(
            title: 'Pesan dan pengingat pasien',
            value: '${reminders.length} item',
            description:
                'Gunakan halaman ini untuk memperbarui pengingat obat, jadwal kontrol, dan tips harian.',
            icon: Icons.notifications_active_outlined,
            onTap: () {
              Navigator.pushReplacementNamed(
                context,
                AdminNotificationsScreen.routeName,
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Area Pengelolaan',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          _ManageSectionCard(
            title: 'Data Penyakit',
            description:
                'Tambahkan pilihan penyakit yang nantinya dipakai oleh pasien saat memilih jenis keluhan.',
            icon: Icons.local_hospital_outlined,
            tint: AppColors.adminPrimaryDark,
            actionLabel: 'Buka Penyakit',
            onTap: () {
              Navigator.pushNamed(context, AdminDiseasesScreen.routeName);
            },
          ),
          const SizedBox(height: 12),
          _ManageSectionCard(
            title: 'Materi Edukasi',
            description:
                'Perbarui isi bacaan utama untuk tiap penyakit yang sudah disiapkan.',
            icon: Icons.auto_stories_rounded,
            tint: AppColors.adminPrimary,
            actionLabel: 'Buka Materi',
            onTap: () {
              Navigator.pushReplacementNamed(context, AdminTopicsScreen.routeName);
            },
          ),
          const SizedBox(height: 12),
          _ManageSectionCard(
            title: 'Panduan Penanganan',
            description:
                'Susun urutan langkah agar panduan pasien mengikuti penyakit yang dipilih.',
            icon: Icons.route_rounded,
            tint: AppColors.adminAccent,
            actionLabel: 'Buka Panduan',
            onTap: () {
              Navigator.pushReplacementNamed(context, AdminGuidesScreen.routeName);
            },
          ),
          const SizedBox(height: 12),
          _ManageSectionCard(
            title: 'Pesan dan Pengingat',
            description:
                'Atur pengingat dan informasi singkat agar tampil sesuai konteks penyakit.',
            icon: Icons.mark_chat_unread_outlined,
            tint: AppColors.warning,
            actionLabel: 'Buka Pesan',
            onTap: () {
              Navigator.pushReplacementNamed(
                context,
                AdminNotificationsScreen.routeName,
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Cuplikan Konten',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ContentPreviewRow(
                  label: 'Materi terbaru',
                  value: topics.isEmpty ? 'Belum ada materi' : topics.last.title,
                ),
                const SizedBox(height: 12),
                _ContentPreviewRow(
                  label: 'Langkah pertama',
                  value: guides.isEmpty ? 'Belum ada langkah' : guides.first.title,
                ),
                const SizedBox(height: 12),
                _ContentPreviewRow(
                  label: 'Pesan teratas',
                  value:
                      reminders.isEmpty ? 'Belum ada pesan' : reminders.first.title,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminWelcomeCard extends StatelessWidget {
  const _AdminWelcomeCard({
    required this.topicCount,
    required this.guideCount,
    required this.reminderCount,
  });

  final int topicCount;
  final int guideCount;
  final int reminderCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.adminPrimaryDark, AppColors.adminPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _todayLabel(),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.84),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Kelola isi aplikasi pasien dalam satu tempat.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Perubahan yang Anda simpan di sini akan langsung dipakai pada halaman edukasi, panduan, dan notifikasi pasien.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _MiniStat(value: '$topicCount', label: 'Materi'),
              const SizedBox(width: 10),
              _MiniStat(value: '$guideCount', label: 'Panduan'),
              const SizedBox(width: 10),
              _MiniStat(value: '$reminderCount', label: 'Pesan'),
            ],
          ),
        ],
      ),
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.86),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.value,
    required this.label,
    required this.note,
    required this.icon,
  });

  final String value;
  final String label;
  final String note;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.adminPrimary, size: 24),
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WideSummaryCard extends StatelessWidget {
  const _WideSummaryCard({
    required this.title,
    required this.value,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String value;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SectionCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: Theme.of(
                      context,
                    ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: AppColors.warning, size: 30),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManageSectionCard extends StatelessWidget {
  const _ManageSectionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.tint,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color tint;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: tint, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 168,
              child: AppPrimaryButton(
                label: actionLabel,
                backgroundColor: tint,
                onPressed: onTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentPreviewRow extends StatelessWidget {
  const _ContentPreviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
