import 'package:flutter/material.dart';

import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/app_buttons.dart';
import '../admin/admin_dashboard_screen.dart';
import '../dashboard/dashboard_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'splash_screen.dart';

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
      AppFeedback.showQueuedIfAny(
        context,
        delay: AppFeedback.queuedRouteTransitionDelay,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9FD2FF), Color(0xFFE3F1FF), Colors.white],
            stops: [0, 0.32, 1],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _BackToSplashButton(
                    onPressed: () {
                      Navigator.pushReplacementNamed(
                        context,
                        SplashScreen.routeName,
                      );
                    },
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 160,
                  height: 160,
                  child: Image.asset(
                    WelcomeScreen._heroImagePath,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Seizure-Track',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Panduan cepat, catatan kejadian, dan pengingat penting untuk orang tua.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                AppPrimaryButton(
                  label: session.isLoggedIn ? 'Lanjutkan' : 'Mulai Sekarang',
                  backgroundColor: AppColors.primary,
                  fullRounded: true,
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
                  label: 'Belum Punya Akun',
                  foregroundColor: AppColors.primaryDark,
                  borderColor: AppColors.primary.withValues(alpha: 0.18),
                  backgroundColor: Colors.white.withValues(alpha: 0.95),
                  fullRounded: true,
                  onPressed: () {
                    Navigator.pushNamed(context, RegisterScreen.routeName);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackToSplashButton extends StatefulWidget {
  const _BackToSplashButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_BackToSplashButton> createState() => _BackToSplashButtonState();
}

class _BackToSplashButtonState extends State<_BackToSplashButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onPressed,
        onHighlightChanged: (value) {
          setState(() {
            _isPressed = value;
          });
        },
        borderRadius: BorderRadius.circular(999),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _isPressed
                ? Colors.white.withValues(alpha: 0.18)
                : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.keyboard_double_arrow_left_rounded,
            size: 40,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
