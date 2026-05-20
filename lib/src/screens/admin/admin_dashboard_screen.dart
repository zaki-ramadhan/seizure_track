import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/content_cards.dart';
import 'admin_guides_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_topics_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  static const routeName = '/admin';

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AppSessionController? _sessionController;
  late Future<AdminOverviewStats> _overviewFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AppFeedback.showQueuedIfAny(
        context,
        delay: AppFeedback.queuedRouteTransitionDelay,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = AppSessionScope.of(context);
    if (!identical(_sessionController, session)) {
      _sessionController = session;
      _overviewFuture = session.loadAdminOverviewStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final topics = content.primaryEducationTopics;
    final guides = content.primaryGuideSteps;
    final reminders = content.primaryReminders;

    return AdminShell(
      title: 'Beranda Admin',
      bottomTab: AdminBottomTab.dashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          const _AdminWelcomeCard(),
          const SizedBox(height: 12),
          AppPrimaryButton(
            label: 'Atur Materi Edukasi',
            icon: Icons.auto_stories_rounded,
            backgroundColor: AppColors.adminPrimary,
            onPressed: () {
              Navigator.pushReplacementNamed(
                context,
                AdminTopicsScreen.routeName,
              );
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Ringkasan',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          _SummaryOverviewCard(
            overviewFuture: _overviewFuture,
            topicCount: topics.length,
            guideCount: guides.length,
            reminderCount: reminders.length,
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
            title: 'Materi Edukasi',
            description:
                'Perbarui isi bacaan utama yang tampil untuk pasien kejang demam.',
            icon: Icons.auto_stories_rounded,
            tint: AppColors.adminPrimary,
            onTap: () {
              Navigator.pushReplacementNamed(
                context,
                AdminTopicsScreen.routeName,
              );
            },
          ),
          const SizedBox(height: 12),
          _ManageSectionCard(
            title: 'Panduan Penanganan',
            description:
                'Susun urutan langkah penanganan pertama yang tampil untuk pasien.',
            icon: Icons.route_rounded,
            tint: AppColors.adminAccent,
            onTap: () {
              Navigator.pushReplacementNamed(
                context,
                AdminGuidesScreen.routeName,
              );
            },
          ),
          const SizedBox(height: 12),
          _ManageSectionCard(
            title: 'Pesan dan Pengingat',
            description:
                'Atur pengingat dan informasi singkat yang tampil untuk pasien.',
            icon: Icons.mark_chat_unread_outlined,
            tint: AppColors.warning,
            onTap: () {
              Navigator.pushReplacementNamed(
                context,
                AdminNotificationsScreen.routeName,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AdminWelcomeCard extends StatelessWidget {
  const _AdminWelcomeCard();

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

class _SummaryOverviewCard extends StatelessWidget {
  const _SummaryOverviewCard({
    required this.overviewFuture,
    required this.topicCount,
    required this.guideCount,
    required this.reminderCount,
  });

  final Future<AdminOverviewStats> overviewFuture;
  final int topicCount;
  final int guideCount;
  final int reminderCount;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gambaran umum data aplikasi dan pengguna.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          FutureBuilder<AdminOverviewStats>(
            future: overviewFuture,
            builder: (context, snapshot) {
              const emptyStats = AdminOverviewStats(
                totalUsers: 0,
                totalAdmins: 0,
                totalChildren: 0,
              );
              final overview = snapshot.data ?? emptyStats;
              final children = <Widget>[
                _SummaryMetricTile(
                  value: '${overview.totalUsers}',
                  label: 'Pengguna terdaftar',
                  icon: Icons.people_alt_outlined,
                  tint: AppColors.adminPrimary,
                ),
                const SizedBox(height: 12),
                _SummaryMetricTile(
                  value: '${overview.totalChildren}',
                  label: 'Anak terdaftar',
                  icon: Icons.child_care_outlined,
                  tint: AppColors.secondary,
                ),
                const SizedBox(height: 12),
                _SummaryMetricTile(
                  value: '$topicCount',
                  label: 'Materi edukasi',
                  icon: Icons.menu_book_rounded,
                  tint: AppColors.adminPrimaryDark,
                ),
                const SizedBox(height: 12),
                _SummaryMetricTile(
                  value: '$guideCount',
                  label: 'Langkah panduan',
                  icon: Icons.route_rounded,
                  tint: AppColors.success,
                ),
                const SizedBox(height: 12),
                _SummaryMetricTile(
                  value: '$reminderCount',
                  label: 'Pesan dan pengingat',
                  icon: Icons.notifications_active_outlined,
                  tint: AppColors.warning,
                ),
              ];

              return Column(children: children);
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.tint,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint.withValues(alpha: 0.14)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: tint, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1,
              color: AppColors.textPrimary,
            ),
          ),
        ],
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
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _AdminNavCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
          const SizedBox(width: 12),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: tint.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminNavCard extends StatefulWidget {
  const _AdminNavCard({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_AdminNavCard> createState() => _AdminNavCardState();
}

class _AdminNavCardState extends State<_AdminNavCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _isPressed
          ? AppColors.adminPrimary.withValues(alpha: 0.03)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: _isPressed
              ? AppColors.adminPrimary.withValues(alpha: 0.28)
              : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (value) {
          if (_isPressed == value) {
            return;
          }
          setState(() {
            _isPressed = value;
          });
        },
        splashColor: AppColors.adminPrimary.withValues(alpha: 0.08),
        highlightColor: AppColors.adminPrimary.withValues(alpha: 0.05),
        child: Padding(padding: const EdgeInsets.all(20), child: widget.child),
      ),
    );
  }
}
