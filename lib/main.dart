import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'src/app.dart';
import 'src/screens/auth/splash_screen.dart';
import 'src/services/device_notification_service.dart';
import 'src/services/firebase/firebase_auth_service.dart';
import 'src/services/firebase/firebase_seed_service.dart';
import 'src/services/firebase/firestore_content_service.dart';
import 'src/services/firebase/firestore_user_service.dart';
import 'src/services/local_cache_service.dart';
import 'src/state/app_content_controller.dart';
import 'src/state/app_session.dart';
import 'src/theme/app_theme.dart';
import 'src/utils/app_feedback.dart';

export 'src/app.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await DeviceNotificationService.instance.handleBackgroundRemoteMessage(
    message,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  runApp(const _SeizureTrackStartupApp());
}

class _SeizureTrackStartupApp extends StatefulWidget {
  const _SeizureTrackStartupApp();

  @override
  State<_SeizureTrackStartupApp> createState() =>
      _SeizureTrackStartupAppState();
}

class _SeizureTrackStartupAppState extends State<_SeizureTrackStartupApp> {
  _BootstrapBundle? _bundle;
  String? _startupError;
  bool _isBootstrapping = true;
  bool _hasEnteredApp = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _isBootstrapping = true;
      _startupError = null;
    });

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );

      final cacheService = LocalCacheService();
      final authService = FirebaseAuthService(FirebaseAuth.instance);
      final userService = FirestoreUserService(
        FirebaseFirestore.instance,
        FirebaseAuth.instance,
      );
      final contentService = FirestoreContentService(
        FirebaseFirestore.instance,
        FirebaseAuth.instance,
      );

      const seedService = FirebaseSeedService();
      try {
        await seedService.seed();
      } catch (_) {}

      final notificationService = DeviceNotificationService.instance;
      await notificationService.initialize();
      await notificationService.initializeRemoteMessaging();
      final sessionController = AppSessionController(
        authService,
        userService,
        cacheService,
        notificationService: notificationService,
      );
      await notificationService.bindPushTokenRefreshHandler(
        sessionController.handleDevicePushTokenRefresh,
      );
      final contentController = AppContentController(contentService);
      await Future.wait([sessionController.load(), contentController.load()]);
      final hadPersistedAdminSession = sessionController.isAdmin;
      final adminReauthMessage = await sessionController
          .enforceAdminReauthOnLaunch();
      if (adminReauthMessage != null) {
        throw StateError(adminReauthMessage);
      }
      if (hadPersistedAdminSession) {
        AppFeedback.queueInfo(
          'Untuk keamanan, silakan login ulang saat aplikasi dibuka kembali.',
        );
      }
      try {
        await notificationService.syncForUser(sessionController.currentUser);
      } catch (error, stackTrace) {
        debugPrint('Startup notification sync failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _bundle = _BootstrapBundle(
          sessionController: sessionController,
          contentController: contentController,
        );
        _isBootstrapping = false;
      });
    } catch (error, stackTrace) {
      debugPrint('SeizureTrack startup failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _bundle = null;
        _isBootstrapping = false;
        _startupError =
            'Aplikasi belum berhasil disiapkan. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void _enterApp() {
    if (_bundle == null) {
      return;
    }
    setState(() {
      _hasEnteredApp = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bundle = _bundle;
    if (_hasEnteredApp && bundle != null) {
      return SeizureTrackApp(
        sessionController: bundle.sessionController,
        contentController: bundle.contentController,
      );
    }

    final continueLabel = bundle?.sessionController.isLoggedIn == true
        ? 'Lanjutkan ke Aplikasi'
        : 'Lanjut ke Halaman Awal';

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Seizure track',
      theme: AppTheme.light(),
      home: SplashScreen(
        isReadyToContinue: !_isBootstrapping && bundle != null,
        continueLabel: continueLabel,
        onContinue: bundle == null ? null : _enterApp,
        errorMessage: _startupError,
        onRetry: _isBootstrapping ? null : _bootstrap,
      ),
    );
  }
}

class _BootstrapBundle {
  const _BootstrapBundle({
    required this.sessionController,
    required this.contentController,
  });

  final AppSessionController sessionController;
  final AppContentController contentController;
}
