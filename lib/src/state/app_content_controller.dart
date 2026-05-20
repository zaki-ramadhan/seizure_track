import 'package:flutter/material.dart';

import '../data/app_content.dart';
import '../services/firebase/firestore_content_service.dart';

class DuplicateGuideNumberException implements Exception {
  const DuplicateGuideNumberException(this.number);

  final int number;
}

class AppContentController extends ChangeNotifier {
  AppContentController(this._contentService);

  final FirestoreContentService _contentService;
  List<EducationTopic> _educationTopics = const [];
  List<GuideStep> _guideSteps = const [];
  List<ReminderItem> _reminders = const [];
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  List<EducationTopic> get educationTopics =>
      List.unmodifiable(_educationTopics);
  List<GuideStep> get guideSteps => List.unmodifiable(_guideSteps);
  List<ReminderItem> get reminders => List.unmodifiable(_reminders);
  List<EducationTopic> get primaryEducationTopics => educationTopics;
  List<GuideStep> get primaryGuideSteps => guideSteps;
  List<ReminderItem> get primaryReminders => reminders
      .where((item) => item.typeKey == ReminderTypeCatalog.tip)
      .toList(growable: false);

  int nextAvailableGuideNumber({String? excludingId}) {
    final usedNumbers = _guideSteps
        .where((item) => item.id != excludingId && item.number > 0)
        .map((item) => item.number)
        .toSet();
    var nextNumber = 1;
    while (usedNumbers.contains(nextNumber)) {
      nextNumber++;
    }
    return nextNumber;
  }

  bool isGuideNumberTaken(int number, {String? excludingId}) {
    return _guideSteps.any(
      (item) => item.number == number && item.id != excludingId,
    );
  }

  Future<void> load() async {
    try {
      await _contentService.ensureDefaults();
      _educationTopics = _sanitizeEducationTopics(
        await _contentService.getEducationTopics(),
      );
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
    _educationTopics = _sanitizeEducationTopics(
      _sortEducationTopics(_upsertById(_educationTopics, topic, (item) => item.id)),
    );
    notifyListeners();
  }

  Future<void> deleteEducationTopic(String id) async {
    await _contentService.deleteEducationTopic(id);
    _educationTopics = _educationTopics
        .where((item) => item.id != id)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> upsertGuideStep(GuideStep step) async {
    if (isGuideNumberTaken(step.number, excludingId: step.id)) {
      throw DuplicateGuideNumberException(step.number);
    }
    await _contentService.upsertGuideStep(step);
    _guideSteps = _sortGuideSteps(
      _upsertById(_guideSteps, step, (item) => item.id),
    );
    notifyListeners();
  }

  Future<void> deleteGuideStep(String id) async {
    await _contentService.deleteGuideStep(id);
    _guideSteps = _guideSteps
        .where((item) => item.id != id)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> upsertReminder(ReminderItem reminder) async {
    await _contentService.upsertReminder(reminder);
    _reminders = _upsertById(_reminders, reminder, (item) => item.id);
    notifyListeners();
  }

  Future<void> deleteReminder(String id) async {
    await _contentService.deleteReminder(id);
    _reminders = _reminders
        .where((item) => item.id != id)
        .toList(growable: false);
    notifyListeners();
  }

  static List<T> _upsertById<T>(
    List<T> items,
    T nextItem,
    String Function(T item) idSelector,
  ) {
    final nextId = idSelector(nextItem);
    final nextItems = items.toList(growable: true);
    final existingIndex = nextItems.indexWhere(
      (item) => idSelector(item) == nextId,
    );
    if (existingIndex >= 0) {
      nextItems[existingIndex] = nextItem;
    } else {
      nextItems.add(nextItem);
    }
    return nextItems.toList(growable: false);
  }

  static List<EducationTopic> _sortEducationTopics(List<EducationTopic> items) {
    const tabOrder = {'Pengertian': 0, 'Penyebab': 1, 'Tanda Gejala': 2};
    final sorted = items.toList(growable: false);
    return [...sorted]..sort((a, b) {
      final left = tabOrder[a.tabLabel] ?? 99;
      final right = tabOrder[b.tabLabel] ?? 99;
      if (left != right) {
        return left.compareTo(right);
      }
      return a.title.compareTo(b.title);
    });
  }

  static List<EducationTopic> _sanitizeEducationTopics(
    List<EducationTopic> items,
  ) {
    const tabOrder = ['Pengertian', 'Penyebab', 'Tanda Gejala'];
    final filtered = items.where((item) {
      if (!tabOrder.contains(item.tabLabel)) {
        return false;
      }
      final haystack = [
        item.id,
        item.tabLabel,
        item.title,
        item.description,
        item.highlightTitle,
        ...item.bullets,
      ].join(' ').toLowerCase();
      return !haystack.contains('debug') && !haystack.contains('runtime');
    }).toList(growable: false);

    final sanitized = <EducationTopic>[];
    for (final tabLabel in tabOrder) {
      final match = filtered.where((item) => item.tabLabel == tabLabel);
      if (match.isNotEmpty) {
        sanitized.add(match.first);
        continue;
      }
      final fallback = AppContentDefaults.educationTopics.firstWhere(
        (item) => item.tabLabel == tabLabel,
      );
      sanitized.add(fallback);
    }
    return sanitized;
  }

  static List<GuideStep> _sortGuideSteps(List<GuideStep> items) {
    final sorted = items.toList(growable: false);
    return [...sorted]..sort((a, b) => a.number.compareTo(b.number));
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
