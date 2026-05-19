import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/app.dart';
import 'src/services/local_cache_service.dart';
import 'src/state/app_content_controller.dart';
import 'src/state/app_session.dart';

export 'src/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final cacheService = LocalCacheService();
  final sessionController = AppSessionController(cacheService);
  final contentController = AppContentController(cacheService);
  await sessionController.load();
  await contentController.load();
  runApp(
    SeizureTrackApp(
      sessionController: sessionController,
      contentController: contentController,
    ),
  );
}
