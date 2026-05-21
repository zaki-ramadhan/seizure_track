import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/admin/admin_account_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/admin_guides_screen.dart';
import 'screens/admin/admin_notifications_screen.dart';
import 'screens/admin/admin_topics_screen.dart';
import 'screens/account/account_screen.dart';
import 'screens/account/change_password_screen.dart';
import 'screens/account/edit_profile_screen.dart';
import 'screens/account/manage_children_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/education/education_screen.dart';
import 'screens/guide/guide_screen.dart';
import 'screens/incident/incident_history_screen.dart';
import 'screens/incident/incident_screen.dart';
import 'screens/notifications/notification_history_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'services/device_notification_service.dart';
import 'state/app_content_controller.dart';
import 'state/app_session.dart';
import 'theme/app_theme.dart';

class SeizureTrackApp extends StatelessWidget {
  const SeizureTrackApp({
    required this.sessionController,
    required this.contentController,
    super.key,
  });

  final AppSessionController sessionController;
  final AppContentController contentController;
  static final navigatorKey = GlobalKey<NavigatorState>();
  static const _shellRoutes = <String>{
    DashboardScreen.routeName,
    EducationScreen.routeName,
    IncidentScreen.routeName,
    NotificationsScreen.routeName,
    AccountScreen.routeName,
    AdminDashboardScreen.routeName,
    AdminTopicsScreen.routeName,
    AdminGuidesScreen.routeName,
    AdminNotificationsScreen.routeName,
    AdminAccountScreen.routeName,
  };

  @override
  Widget build(BuildContext context) {
    DeviceNotificationService.instance.attachNavigator(navigatorKey);
    final resolvedInitialRoute = sessionController.isAdmin
        ? AdminDashboardScreen.routeName
        : sessionController.isLoggedIn
        ? DashboardScreen.routeName
        : WelcomeScreen.routeName;

    final routes = <String, WidgetBuilder>{
      SplashScreen.routeName: (context) => SplashScreen(
        isReadyToContinue: true,
        continueLabel: 'Lanjut ke Halaman Awal',
        onContinue: () {
          Navigator.pushReplacementNamed(context, WelcomeScreen.routeName);
        },
      ),
      WelcomeScreen.routeName: (context) => const WelcomeScreen(),
      LoginScreen.routeName: (context) => const LoginScreen(),
      RegisterScreen.routeName: (context) => const RegisterScreen(),
      AdminAccountScreen.routeName: (context) => const AdminAccountScreen(),
      AdminDashboardScreen.routeName: (context) => const AdminDashboardScreen(),
      AdminTopicsScreen.routeName: (context) => const AdminTopicsScreen(),
      AdminGuidesScreen.routeName: (context) => const AdminGuidesScreen(),
      AdminNotificationsScreen.routeName: (context) =>
          const AdminNotificationsScreen(),
      AccountScreen.routeName: (context) => const AccountScreen(),
      EditProfileScreen.routeName: (context) => const EditProfileScreen(),
      ManageChildrenScreen.routeName: (context) => const ManageChildrenScreen(),
      ChangePasswordScreen.routeName: (context) => const ChangePasswordScreen(),
      DashboardScreen.routeName: (context) => const DashboardScreen(),
      EducationScreen.routeName: (context) => const EducationScreen(),
      GuideScreen.routeName: (context) => const GuideScreen(),
      IncidentScreen.routeName: (context) => const IncidentScreen(),
      IncidentHistoryScreen.routeName: (context) =>
          const IncidentHistoryScreen(),
      NotificationsScreen.routeName: (context) => const NotificationsScreen(),
      NotificationHistoryScreen.routeName: (context) =>
          const NotificationHistoryScreen(),
    };
    return AppSessionScope(
      controller: sessionController,
      child: AppContentScope(
        controller: contentController,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'Seizure track',
          theme: AppTheme.light(),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: resolvedInitialRoute,
          onGenerateRoute: (settings) {
            final builder = routes[settings.name];
            if (builder == null) {
              return null;
            }

            if (_shellRoutes.contains(settings.name)) {
              return PageRouteBuilder<void>(
                settings: settings,
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
                pageBuilder: (context, animation, secondaryAnimation) =>
                    builder(context),
              );
            }

            return PageRouteBuilder<void>(
              settings: settings,
              transitionDuration: const Duration(milliseconds: 280),
              reverseTransitionDuration: const Duration(milliseconds: 280),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  builder(context),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    final incomingPosition =
                        Tween<Offset>(
                          begin: const Offset(1, 0),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                            reverseCurve: Curves.easeInCubic,
                          ),
                        );

                    final outgoingPosition =
                        Tween<Offset>(
                          begin: Offset.zero,
                          end: const Offset(-0.18, 0),
                        ).animate(
                          CurvedAnimation(
                            parent: secondaryAnimation,
                            curve: Curves.easeOutCubic,
                            reverseCurve: Curves.easeInCubic,
                          ),
                        );

                    return SlideTransition(
                      position: outgoingPosition,
                      child: SlideTransition(
                        position: incomingPosition,
                        child: child,
                      ),
                    );
                  },
            );
          },
        ),
      ),
    );
  }
}
