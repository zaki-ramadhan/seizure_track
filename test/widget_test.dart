import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:seizure_track/main.dart';
import 'package:seizure_track/src/screens/admin/admin_dashboard_screen.dart';
import 'package:seizure_track/src/services/local_cache_service.dart';
import 'package:seizure_track/src/state/app_content_controller.dart';
import 'package:seizure_track/src/state/app_session.dart';

Future<SeizureTrackApp> _buildApp() async {
  final cacheService = LocalCacheService();
  final sessionController = AppSessionController(cacheService);
  final contentController = AppContentController(cacheService);
  await sessionController.load();
  await contentController.load();
  return SeizureTrackApp(
    sessionController: sessionController,
    contentController: contentController,
  );
}

void main() {
  testWidgets('renders seizure track welcome screen', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(await _buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Seizure-Track'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });

  testWidgets('renders admin dashboard from stored admin session', (tester) async {
    SharedPreferences.setMockInitialValues({
      'active_email': 'admin@seizuretrack.local',
      'active_session_mode': 'admin',
    });

    await tester.pumpWidget(await _buildApp());
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardScreen), findsOneWidget);
    expect(find.text('Beranda Admin'), findsOneWidget);
    expect(find.text('Atur Materi Edukasi'), findsOneWidget);
  });

  testWidgets('falls back safely when cached content payload is corrupt', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'education_topics': 'not-json',
      'guide_steps': '{"invalid":true}',
      'reminders': '[}',
    });

    await tester.pumpWidget(await _buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Seizure-Track'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
