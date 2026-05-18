import 'package:flutter/material.dart';

import '../screens/account/account_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/education/education_screen.dart';
import '../screens/incident/incident_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../theme/app_colors.dart';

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
    final actionWidgets = <Widget>[
      if (showNotificationAction)
        IconButton(
          onPressed: () {
            final currentRoute = ModalRoute.of(context)?.settings.name;
            if (currentRoute != '/notifications') {
              Navigator.pushNamed(context, '/notifications');
            }
          },
          icon: const Icon(Icons.notifications_none_rounded),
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
        child: ColoredBox(color: AppColors.background, child: child),
      ),
      bottomNavigationBar: bottomTab == null
          ? null
          : BottomNavigationBar(
              currentIndex: bottomTab!.index,
              onTap: (index) =>
                  _onBottomTap(context, AppBottomTab.values[index]),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_filled, size: 30),
                  label: 'Beranda',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.menu_book_rounded, size: 30),
                  label: 'Edukasi',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long_rounded, size: 30),
                  label: 'Catatan',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.notifications_none_rounded, size: 30),
                  label: 'Notifikasi',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline_rounded, size: 30),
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
