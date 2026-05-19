import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'src/app.dart';
import 'src/services/firebase/firebase_auth_service.dart';
import 'src/services/firebase/firebase_seed_service.dart';
import 'src/services/firebase/firestore_content_service.dart';
import 'src/services/firebase/firestore_user_service.dart';
import 'src/services/local_cache_service.dart';
import 'src/state/app_content_controller.dart';
import 'src/state/app_session.dart';

export 'src/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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

  final sessionController = AppSessionController(
    authService,
    userService,
    cacheService,
  );
  final contentController = AppContentController(contentService);
  await sessionController.load();
  await contentController.load();
  runApp(
    SeizureTrackApp(
      sessionController: sessionController,
      contentController: contentController,
    ),
  );
}
