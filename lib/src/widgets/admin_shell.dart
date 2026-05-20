import 'dart:async';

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

class AdminShell extends StatefulWidget {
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
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> with WidgetsBindingObserver {
  static const _adminSessionTimeout = Duration(minutes: 15);

  AppSessionController? _session;
  Timer? _idleTimer;
  DateTime _lastInteractionAt = DateTime.now();
  DateTime? _backgroundedAt;
  bool _isHandlingTimeout = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = AppSessionScope.of(context);
    if (!identical(_session, session)) {
      _session = session;
      if (session.isAdmin) {
        _markInteraction();
      } else {
        _cancelIdleTimer();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = _session;
    if (session == null || !session.isAdmin || _isHandlingTimeout) {
      return;
    }

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _backgroundedAt ??= DateTime.now();
      _cancelIdleTimer();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final backgroundedAt = _backgroundedAt;
      _backgroundedAt = null;
      if (backgroundedAt != null &&
          DateTime.now().difference(backgroundedAt) >= _adminSessionTimeout) {
        _handleAdminSessionTimeout();
        return;
      }
      _markInteraction();
      return;
    }

    if (state == AppLifecycleState.detached) {
      _cancelIdleTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelIdleTimer();
    super.dispose();
  }

  void _cancelIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  void _markInteraction() {
    if (!mounted || _isHandlingTimeout) {
      return;
    }
    final session = _session;
    if (session == null || !session.isAdmin) {
      _cancelIdleTimer();
      return;
    }
    _lastInteractionAt = DateTime.now();
    _scheduleIdleTimer();
  }

  void _scheduleIdleTimer() {
    _cancelIdleTimer();
    final remaining =
        _adminSessionTimeout - DateTime.now().difference(_lastInteractionAt);
    if (remaining <= Duration.zero) {
      _handleAdminSessionTimeout();
      return;
    }
    _idleTimer = Timer(remaining, _handleAdminSessionTimeout);
  }

  Future<void> _handleAdminSessionTimeout() async {
    if (!mounted || _isHandlingTimeout) {
      return;
    }
    final session = _session ?? AppSessionScope.of(context);
    if (!session.isAdmin) {
      return;
    }

    _isHandlingTimeout = true;
    _cancelIdleTimer();
    final message = await session.logout();
    if (!mounted) {
      return;
    }

    if (message != null) {
      _isHandlingTimeout = false;
      AppFeedback.error(context, message);
      _markInteraction();
      return;
    }

    AppFeedback.queueInfo('Sesi admin berakhir karena tidak aktif.');
    Navigator.pushNamedAndRemoveUntil(
      context,
      LoginScreen.routeName,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    if (!session.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }
        if (session.isLoggedIn) {
          AppFeedback.queueError('Halaman ini hanya untuk akun admin.');
        }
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

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _markInteraction(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FAFD),
        appBar: AppBar(
          backgroundColor: AppColors.adminPrimaryDark,
          foregroundColor: Colors.white,
          automaticallyImplyLeading: false,
          title: Text(
            widget.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          actions: [
            ...?widget.actions,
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
                  danger: true,
                );
                if (confirmed != true || !context.mounted) {
                  return;
                }
                final message = await session.logout();
                if (!context.mounted) {
                  return;
                }
                if (message != null) {
                  AppFeedback.error(context, message);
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
        body: SafeArea(child: widget.child),
        bottomNavigationBar: widget.bottomTab == null
            ? null
            : BottomNavigationBar(
                currentIndex: widget.bottomTab!.index,
                type: BottomNavigationBarType.fixed,
                selectedItemColor: AppColors.adminPrimaryDark,
                unselectedItemColor: AppColors.textSecondary,
                backgroundColor: Colors.white,
                selectedFontSize: 12,
                unselectedFontSize: 12,
                selectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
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
      ),
    );
  }

  void _onTap(BuildContext context, AdminBottomTab target) {
    if (target == widget.bottomTab) {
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
