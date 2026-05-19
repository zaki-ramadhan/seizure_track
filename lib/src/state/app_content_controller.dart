import 'package:flutter/material.dart';

import '../data/app_content.dart';
import '../services/firebase/firestore_content_service.dart';

class AppContentController extends ChangeNotifier {
  AppContentController(this._contentService);

  final FirestoreContentService _contentService;
  List<EducationTopic> _educationTopics = const [];
  List<GuideStep> _guideSteps = const [];
  List<ReminderItem> _reminders = const [];
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  List<EducationTopic> get educationTopics => List.unmodifiable(_educationTopics);
  List<GuideStep> get guideSteps => List.unmodifiable(_guideSteps);
  List<ReminderItem> get reminders => List.unmodifiable(_reminders);
  List<EducationTopic> get primaryEducationTopics => educationTopics;
  List<GuideStep> get primaryGuideSteps => guideSteps;
  List<ReminderItem> get primaryReminders => reminders;

  Future<void> load() async {
    try {
      await _contentService.ensureDefaults();
      _educationTopics = await _contentService.getEducationTopics();
      _guideSteps = await _contentService.getGuideSteps();
      _reminders = await _contentService.getReminders();
    } catch (_) {
      _educationTopics = AppContentDefaults.educationTopics;
      _guideSteps = AppContentDefaults.guideSteps;
      _reminders = AppContentDefaults.reminders;
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> upsertEducationTopic(EducationTopic topic) async {
    await _contentService.upsertEducationTopic(topic);
    _educationTopics = await _contentService.getEducationTopics();
    notifyListeners();
  }

  Future<void> deleteEducationTopic(String id) async {
    await _contentService.deleteEducationTopic(id);
    _educationTopics = await _contentService.getEducationTopics();
    notifyListeners();
  }

  Future<void> upsertGuideStep(GuideStep step) async {
    await _contentService.upsertGuideStep(step);
    _guideSteps = await _contentService.getGuideSteps();
    notifyListeners();
  }

  Future<void> deleteGuideStep(String id) async {
    await _contentService.deleteGuideStep(id);
    _guideSteps = await _contentService.getGuideSteps();
    notifyListeners();
  }

  Future<void> upsertReminder(ReminderItem reminder) async {
    await _contentService.upsertReminder(reminder);
    _reminders = await _contentService.getReminders();
    notifyListeners();
  }

  Future<void> deleteReminder(String id) async {
    await _contentService.deleteReminder(id);
    _reminders = await _contentService.getReminders();
    notifyListeners();
  }
}

class AppContentScope extends InheritedNotifier<AppContentController> {
  const AppContentScope({
    required AppContentController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppContentController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppContentScope>();
    assert(scope != null, 'AppContentScope tidak ditemukan di tree.');
    return scope!.notifier!;
  }
}
