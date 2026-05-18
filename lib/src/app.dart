import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/account/account_screen.dart';
import 'screens/account/change_password_screen.dart';
import 'screens/account/edit_profile_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/education/education_screen.dart';
import 'screens/guide/guide_screen.dart';
import 'screens/incident/incident_screen.dart';
import 'screens/notifications/notification_history_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'state/app_session.dart';
import 'theme/app_theme.dart';

class SeizureTrackApp extends StatelessWidget {
  const SeizureTrackApp({required this.sessionController, super.key});

  final AppSessionController sessionController;
  static const _shellRoutes = <String>{
    DashboardScreen.routeName,
    EducationScreen.routeName,
    IncidentScreen.routeName,
    NotificationsScreen.routeName,
    AccountScreen.routeName,
  };

  @override
  Widget build(BuildContext context) {
    final routes = <String, WidgetBuilder>{
      WelcomeScreen.routeName: (context) => const WelcomeScreen(),
      LoginScreen.routeName: (context) => const LoginScreen(),
      RegisterScreen.routeName: (context) => const RegisterScreen(),
      AccountScreen.routeName: (context) => const AccountScreen(),
      EditProfileScreen.routeName: (context) => const EditProfileScreen(),
      ChangePasswordScreen.routeName: (context) => const ChangePasswordScreen(),
      DashboardScreen.routeName: (context) => const DashboardScreen(),
      EducationScreen.routeName: (context) => const EducationScreen(),
      GuideScreen.routeName: (context) => const GuideScreen(),
      IncidentScreen.routeName: (context) => const IncidentScreen(),
      NotificationsScreen.routeName: (context) => const NotificationsScreen(),
      NotificationHistoryScreen.routeName: (context) =>
          const NotificationHistoryScreen(),
    };

    return AppSessionScope(
      controller: sessionController,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Seizure-Track',
        theme: AppTheme.light(),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: sessionController.isLoggedIn
            ? DashboardScreen.routeName
            : WelcomeScreen.routeName,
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
    );
  }
}
