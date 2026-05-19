import 'package:flutter/material.dart';

import '../screens/admin/admin_account_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_guides_screen.dart';
import '../screens/admin/admin_notifications_screen.dart';
import '../screens/admin/admin_topics_screen.dart';
import '../screens/auth/login_screen.dart';
import '../state/app_session.dart';
import '../theme/app_colors.dart';
import '../utils/app_dialogs.dart';
import '../utils/app_feedback.dart';

enum AdminBottomTab { dashboard, topics, guides, notifications, account }

class AdminShell extends StatelessWidget {
  const AdminShell({
    required this.title,
    required this.child,
    this.bottomTab,
    this.actions,
    super.key,
  });

  final String title;
  final Widget child;
  final AdminBottomTab? bottomTab;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    if (!session.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }
        AppFeedback.queueError('Halaman ini hanya untuk akun admin.');
        Navigator.pushNamedAndRemoveUntil(
          context,
          LoginScreen.routeName,
          (route) => false,
        );
      });
      return const Scaffold(
        backgroundColor: Color(0xFFF7FAFD),
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFD),
      appBar: AppBar(
        backgroundColor: AppColors.adminPrimaryDark,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          ...?actions,
          IconButton(
            tooltip: 'Keluar admin',
            onPressed: () async {
              final confirmed = await AppDialogs.confirm(
                context,
                title: 'Keluar dari panel admin?',
                message:
                    'Sesi admin akan diakhiri dan Anda akan kembali ke halaman login.',
                confirmText: 'Keluar',
                cancelText: 'Batal',
              );
              if (confirmed != true || !context.mounted) {
                return;
              }
              try {
                await session.logout();
              } catch (_) {
                if (!context.mounted) {
                  return;
                }
                AppFeedback.error(
                  context,
                  'Gagal keluar dari panel admin. Silakan coba lagi.',
                );
                return;
              }
              if (!context.mounted) {
                return;
              }
              AppFeedback.queueSuccess('Berhasil keluar dari panel admin.');
              Navigator.pushNamedAndRemoveUntil(
                context,
                LoginScreen.routeName,
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(child: child),
      bottomNavigationBar: bottomTab == null
          ? null
          : BottomNavigationBar(
              currentIndex: bottomTab!.index,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: AppColors.adminPrimaryDark,
              unselectedItemColor: AppColors.textSecondary,
              backgroundColor: Colors.white,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
              onTap: (index) => _onTap(context, AdminBottomTab.values[index]),
              items: [
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(
                    icon: Icons.dashboard_customize_outlined,
                  ),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.dashboard_customize_rounded,
                    color: AppColors.adminPrimaryDark,
                  ),
                  label: 'Beranda',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.auto_stories_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.auto_stories_rounded,
                    color: AppColors.adminPrimaryDark,
                  ),
                  label: 'Edukasi',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.rule_folder_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.rule_folder_rounded,
                    color: AppColors.adminPrimaryDark,
                  ),
                  label: 'Panduan',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.campaign_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.campaign_rounded,
                    color: AppColors.adminPrimaryDark,
                  ),
                  label: 'Pesan',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.person_outline_rounded),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.person_rounded,
                    color: AppColors.adminPrimaryDark,
                  ),
                  label: 'Akun',
                ),
              ],
            ),
    );
  }

  void _onTap(BuildContext context, AdminBottomTab target) {
    if (target == bottomTab) {
      return;
    }

    final routeName = switch (target) {
      AdminBottomTab.dashboard => AdminDashboardScreen.routeName,
      AdminBottomTab.topics => AdminTopicsScreen.routeName,
      AdminBottomTab.guides => AdminGuidesScreen.routeName,
      AdminBottomTab.notifications => AdminNotificationsScreen.routeName,
      AdminBottomTab.account => AdminAccountScreen.routeName,
    };

    Navigator.pushReplacementNamed(context, routeName);
  }
}

class _ActiveNavIcon extends StatelessWidget {
  const _ActiveNavIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Icon(icon, size: 26, color: color),
    );
  }
}

class _InactiveNavIcon extends StatelessWidget {
  const _InactiveNavIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Icon(icon, size: 26, color: AppColors.textSecondary);
  }
}
