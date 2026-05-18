// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:seizure_track/main.dart';
import 'package:seizure_track/src/services/local_cache_service.dart';
import 'package:seizure_track/src/state/app_session.dart';

void main() {
  testWidgets('renders seizure track welcome screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      SeizureTrackApp(
        sessionController: AppSessionController(LocalCacheService()),
      ),
    );

    expect(find.text('Seizure-Track'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });
}
