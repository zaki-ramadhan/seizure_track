import 'package:flutter/material.dart';

import '../data/app_content.dart';
import '../services/local_cache_service.dart';

class AppContentController extends ChangeNotifier {
  AppContentController(this._cacheService);

  final LocalCacheService _cacheService;
  List<DiseaseProfile> _diseases = const [];
  List<EducationTopic> _educationTopics = const [];
  List<GuideStep> _guideSteps = const [];
  List<ReminderItem> _reminders = const [];
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  List<DiseaseProfile> get diseases => List.unmodifiable(_diseases);
  List<EducationTopic> get educationTopics => List.unmodifiable(_educationTopics);
  List<GuideStep> get guideSteps => List.unmodifiable(_guideSteps);
  List<ReminderItem> get reminders => List.unmodifiable(_reminders);
  String get primaryDiseaseId => AppContentDefaults.diseases.first.id;
  List<EducationTopic> get primaryEducationTopics =>
      topicsForDisease(primaryDiseaseId);
  List<GuideStep> get primaryGuideSteps => guidesForDisease(primaryDiseaseId);
  List<ReminderItem> get primaryReminders => remindersForDisease(primaryDiseaseId);
  DiseaseProfile diseaseById(String id) =>
      _diseases.firstWhere((item) => item.id == id, orElse: () => _diseases.first);
  List<EducationTopic> topicsForDisease(String diseaseId) =>
      _educationTopics.where((item) => item.diseaseId == diseaseId).toList();
  List<GuideStep> guidesForDisease(String diseaseId) =>
      _guideSteps.where((item) => item.diseaseId == diseaseId).toList()
        ..sort((a, b) => a.number.compareTo(b.number));
  List<ReminderItem> remindersForDisease(String diseaseId) =>
      _reminders.where((item) => item.diseaseId == diseaseId).toList();

  Future<void> load() async {
    try {
      final storedDiseases = await _cacheService.getDiseaseMaps();
      final storedTopics = await _cacheService.getEducationTopicMaps();
      final storedGuides = await _cacheService.getGuideStepMaps();
      final storedReminders = await _cacheService.getReminderMaps();

      _diseases = storedDiseases.isEmpty
          ? AppContentDefaults.diseases
          : storedDiseases.map(DiseaseProfile.fromJson).toList();
      _educationTopics = storedTopics.isEmpty
          ? AppContentDefaults.educationTopics
          : storedTopics.map(EducationTopic.fromJson).toList();
      _guideSteps = storedGuides.isEmpty
          ? AppContentDefaults.guideSteps
          : storedGuides.map(GuideStep.fromJson).toList()
            ..sort((a, b) => a.number.compareTo(b.number));
      _reminders = storedReminders.isEmpty
          ? AppContentDefaults.reminders
          : storedReminders.map(ReminderItem.fromJson).toList();
    } catch (_) {
      _diseases = AppContentDefaults.diseases;
      _educationTopics = AppContentDefaults.educationTopics;
      _guideSteps = AppContentDefaults.guideSteps;
      _reminders = AppContentDefaults.reminders;
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> upsertEducationTopic(EducationTopic topic) async {
    final index = _educationTopics.indexWhere((item) => item.id == topic.id);
    if (index == -1) {
      _educationTopics = [..._educationTopics, topic];
    } else {
      final updated = [..._educationTopics];
      updated[index] = topic;
      _educationTopics = updated;
    }
    await _cacheService.saveEducationTopicMaps(
      _educationTopics.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
  }

  Future<void> upsertDisease(DiseaseProfile disease) async {
    final index = _diseases.indexWhere((item) => item.id == disease.id);
    if (index == -1) {
      _diseases = [..._diseases, disease];
    } else {
      final updated = [..._diseases];
      updated[index] = disease;
      _diseases = updated;
    }
    await _cacheService.saveDiseaseMaps(
      _diseases.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
  }

  Future<bool> deleteDisease(String id) async {
    if (_diseases.length <= 1) {
      return false;
    }
    _diseases = _diseases.where((item) => item.id != id).toList();
    _educationTopics = _educationTopics.where((item) => item.diseaseId != id).toList();
    _guideSteps = _guideSteps.where((item) => item.diseaseId != id).toList();
    _reminders = _reminders.where((item) => item.diseaseId != id).toList();
    await _cacheService.saveDiseaseMaps(
      _diseases.map((item) => item.toJson()).toList(growable: false),
    );
    await _cacheService.saveEducationTopicMaps(
      _educationTopics.map((item) => item.toJson()).toList(growable: false),
    );
    await _cacheService.saveGuideStepMaps(
      _guideSteps.map((item) => item.toJson()).toList(growable: false),
    );
    await _cacheService.saveReminderMaps(
      _reminders.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
    return true;
  }

  Future<void> deleteEducationTopic(String id) async {
    _educationTopics = _educationTopics.where((item) => item.id != id).toList();
    await _cacheService.saveEducationTopicMaps(
      _educationTopics.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
  }

  Future<void> upsertGuideStep(GuideStep step) async {
    final index = _guideSteps.indexWhere((item) => item.id == step.id);
    if (index == -1) {
      _guideSteps = [..._guideSteps, step];
    } else {
      final updated = [..._guideSteps];
      updated[index] = step;
      _guideSteps = updated;
    }
    _guideSteps = [..._guideSteps]..sort((a, b) => a.number.compareTo(b.number));
    await _cacheService.saveGuideStepMaps(
      _guideSteps.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
  }

  Future<void> deleteGuideStep(String id) async {
    _guideSteps = _guideSteps.where((item) => item.id != id).toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    await _cacheService.saveGuideStepMaps(
      _guideSteps.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
  }

  Future<void> upsertReminder(ReminderItem reminder) async {
    final index = _reminders.indexWhere((item) => item.id == reminder.id);
    if (index == -1) {
      _reminders = [..._reminders, reminder];
    } else {
      final updated = [..._reminders];
      updated[index] = reminder;
      _reminders = updated;
    }
    await _cacheService.saveReminderMaps(
      _reminders.map((item) => item.toJson()).toList(growable: false),
    );
    notifyListeners();
  }

  Future<void> deleteReminder(String id) async {
    _reminders = _reminders.where((item) => item.id != id).toList();
    await _cacheService.saveReminderMaps(
      _reminders.map((item) => item.toJson()).toList(growable: false),
    );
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
