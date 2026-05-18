import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/app.dart';
import 'src/services/local_cache_service.dart';
import 'src/state/app_session.dart';

export 'src/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final sessionController = AppSessionController(LocalCacheService());
  await sessionController.load();
  runApp(SeizureTrackApp(sessionController: sessionController));
}
