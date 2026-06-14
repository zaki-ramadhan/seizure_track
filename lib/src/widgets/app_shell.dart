import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/device_notification_service.dart';
import '../state/app_content_controller.dart';
import '../state/app_session.dart';
import '../screens/account/account_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/education/education_screen.dart';
import '../screens/incident/incident_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../theme/app_colors.dart';

import 'offline_banner.dart';

enum AppBottomTab { home, education, incident, notifications, account }

class AppShell extends StatelessWidget {
  const AppShell({
    required this.title,
    required this.child,
    this.actions,
    this.showBackButton = true,
    this.showNotificationAction = true,
    this.leading,
    this.bottomTab,
    this.fallbackRoute,
    super.key,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final bool showBackButton;
  final bool showNotificationAction;
  final Widget? leading;
  final AppBottomTab? bottomTab;
  final String? fallbackRoute;

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    final actionWidgets = <Widget>[
      if (showNotificationAction)
        _NotificationActionButton(
          currentUser: session.currentUser,
          onTap: () async {
            final currentRoute = ModalRoute.of(context)?.settings.name;
            if (currentRoute != NotificationsScreen.routeName) {
              await Navigator.pushNamed(context, NotificationsScreen.routeName);
            }
          },
        ),
      ...?actions,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        leading: showBackButton
            ? IconButton(
                onPressed: () => _handleBack(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
              )
            : leading,
        actions: actionWidgets,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: ColoredBox(color: AppColors.background, child: child),
            ),
          ],
        ),
      ),
      bottomNavigationBar: bottomTab == null
          ? null
          : BottomNavigationBar(
              currentIndex: bottomTab!.index,
              selectedItemColor: AppColors.primary,
              unselectedItemColor: AppColors.textSecondary,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
              onTap: (index) =>
                  _onBottomTap(context, AppBottomTab.values[index]),
              items: [
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.home_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.home_filled,
                    color: AppColors.primary,
                  ),
                  label: 'Beranda',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.menu_book_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.menu_book_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'Edukasi',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.receipt_long_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.receipt_long_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'Catatan',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.notifications_outlined),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.notifications_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'Notifikasi',
                ),
                BottomNavigationBarItem(
                  icon: _InactiveNavIcon(icon: Icons.person_outline_rounded),
                  activeIcon: _ActiveNavIcon(
                    icon: Icons.person_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'Akun',
                ),
              ],
            ),
    );
  }

  void _handleBack(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }

    if (fallbackRoute != null) {
      navigator.pushReplacementNamed(fallbackRoute!);
      return;
    }

    navigator.pushReplacementNamed(DashboardScreen.routeName);
  }

  void _onBottomTap(BuildContext context, AppBottomTab target) {
    if (target == bottomTab) {
      return;
    }

    final routeName = switch (target) {
      AppBottomTab.home => DashboardScreen.routeName,
      AppBottomTab.education => EducationScreen.routeName,
      AppBottomTab.incident => IncidentScreen.routeName,
      AppBottomTab.notifications => NotificationsScreen.routeName,
      AppBottomTab.account => AccountScreen.routeName,
    };

    Navigator.pushReplacementNamed(context, routeName);
  }
}

class _NotificationActionButton extends StatefulWidget {
  const _NotificationActionButton({
    required this.currentUser,
    required this.onTap,
  });

  final AppUser? currentUser;
  final Future<void> Function() onTap;

  @override
  State<_NotificationActionButton> createState() =>
      _NotificationActionButtonState();
}

class _NotificationActionButtonState extends State<_NotificationActionButton> {
  late Future<int> _unreadCountFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshUnreadCount();
  }

  void _refreshUnreadCount() {
    final content = AppContentScope.of(context);
    _unreadCountFuture = DeviceNotificationService.instance
        .loadUnreadInAppNotificationCount(
          user: widget.currentUser,
          tipReminders: content.primaryReminders,
        );
  }

  Future<void> _handleTap() async {
    await widget.onTap();
    if (!mounted) {
      return;
    }
    setState(_refreshUnreadCount);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _unreadCountFuture,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return IconButton(
          onPressed: _handleTap,
          icon: _IconBadge(
            icon: Icons.notifications_none_rounded,
            count: count,
          ),
        );
      },
    );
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
      child: Icon(icon, size: 27, color: color),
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

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        if (count > 0)
          Positioned(
            right: -6,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              constraints: const BoxConstraints(minWidth: 16),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
