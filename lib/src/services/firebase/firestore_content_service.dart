import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/app_content.dart';

class FirestoreContentService {
  FirestoreContentService(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _educationTopics =>
      _firestore.collection('education_topics');
  CollectionReference<Map<String, dynamic>> get _guideSteps =>
      _firestore.collection('guide_steps');
  CollectionReference<Map<String, dynamic>> get _reminders =>
      _firestore.collection('reminders');

  Future<void> ensureDefaults() async {
    final topics = await _educationTopics.limit(1).get();
    final guides = await _guideSteps.limit(1).get();
    final reminders = await _reminders.limit(1).get();
    if (topics.docs.isNotEmpty && guides.docs.isNotEmpty && reminders.docs.isNotEmpty) {
      return;
    }

    final batch = _firestore.batch();
    if (topics.docs.isEmpty) {
      for (final topic in AppContentDefaults.educationTopics) {
        batch.set(_educationTopics.doc(topic.id), topic.toJson());
      }
    }
    if (guides.docs.isEmpty) {
      for (final step in AppContentDefaults.guideSteps) {
        batch.set(_guideSteps.doc(step.id), step.toJson());
      }
    }
    if (reminders.docs.isEmpty) {
      for (final reminder in AppContentDefaults.reminders) {
        batch.set(_reminders.doc(reminder.id), reminder.toJson());
      }
    }
    await batch.commit();
  }

  Future<List<EducationTopic>> getEducationTopics() async {
    final query = await _educationTopics.get();
    final items = query.docs
        .map((doc) => EducationTopic.fromJson(doc.data()))
        .toList(growable: false);
    const tabOrder = {
      'Pengertian': 0,
      'Penyebab': 1,
      'Tanda Gejala': 2,
    };
    return [...items]
      ..sort((a, b) {
        final left = tabOrder[a.tabLabel] ?? 99;
        final right = tabOrder[b.tabLabel] ?? 99;
        if (left != right) {
          return left.compareTo(right);
        }
        return a.title.compareTo(b.title);
      });
  }

  Future<List<GuideStep>> getGuideSteps() async {
    final query = await _guideSteps.get();
    final items = query.docs
        .map((doc) => GuideStep.fromJson(doc.data()))
        .toList(growable: false);
    return [...items]..sort((a, b) => a.number.compareTo(b.number));
  }

  Future<List<ReminderItem>> getReminders() async {
    final query = await _reminders.get();
    final items = query.docs
        .map((doc) => ReminderItem.fromJson(doc.data()))
        .toList(growable: false);
    return items;
  }

  Future<void> upsertEducationTopic(EducationTopic topic) async {
    await _educationTopics.doc(topic.id).set(topic.toJson());
  }

  Future<void> deleteEducationTopic(String id) async {
    await _educationTopics.doc(id).delete();
  }

  Future<void> upsertGuideStep(GuideStep step) async {
    await _guideSteps.doc(step.id).set(step.toJson());
  }

  Future<void> deleteGuideStep(String id) async {
    await _guideSteps.doc(id).delete();
  }

  Future<void> upsertReminder(ReminderItem reminder) async {
    await _reminders.doc(reminder.id).set(reminder.toJson());
  }

  Future<void> deleteReminder(String id) async {
    await _reminders.doc(id).delete();
  }
}
