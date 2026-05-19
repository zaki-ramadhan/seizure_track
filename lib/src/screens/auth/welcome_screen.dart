import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../state/app_session.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/app_buttons.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_login_screen.dart';
import '../dashboard/dashboard_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  static const routeName = '/';
  static const _heroImagePath = 'assets/img/starter img.png';

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AppFeedback.showQueuedIfAny(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.starterAccent,
              AppColors.starterPrimary,
              AppColors.starterSecondary,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Image.asset(
                  WelcomeScreen._heroImagePath,
                  width: 164,
                  height: 164,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 24),
                Text(
                  'Seizure-Track',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Panduan cepat, catatan kejadian, dan pengingat penting untuk orang tua.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
                const Spacer(),
                AppPrimaryButton(
                  label: session.isLoggedIn ? 'Lanjutkan' : 'Masuk',
                  backgroundColor: AppColors.primaryDark,
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      session.isAdmin
                          ? AdminDashboardScreen.routeName
                          : session.isLoggedIn
                          ? DashboardScreen.routeName
                          : LoginScreen.routeName,
                    );
                  },
                ),
                const SizedBox(height: 12),
                AppSecondaryButton(
                  label: 'Daftar',
                  foregroundColor: AppColors.secondary,
                  borderColor: Color(0xFFD7EEF3),
                  onPressed: () {
                    Navigator.pushNamed(context, RegisterScreen.routeName);
                  },
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AdminLoginScreen.routeName);
                  },
                  child: const Text(
                    'Masuk sebagai admin',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacementNamed(
                      context,
                      DashboardScreen.routeName,
                    );
                  },
                  child: const Text(
                    'Lihat rancangan aplikasi',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
