import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../data/app_content.dart';

class FirestoreContentService {
  FirestoreContentService(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  static const _operationTimeout = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> get _educationTopics =>
      _firestore.collection('education_topics');
  CollectionReference<Map<String, dynamic>> get _guideSteps =>
      _firestore.collection('guide_steps');
  CollectionReference<Map<String, dynamic>> get _reminders =>
      _firestore.collection('reminders');
  String get _projectId => _firestore.app.options.projectId;
  bool get _preferRestForWrites => !kIsWeb && Platform.isWindows;

  Future<QuerySnapshot<Map<String, dynamic>>> _getWithFallback(
    Query<Map<String, dynamic>> query,
  ) async {
    try {
      return await query.get().timeout(const Duration(seconds: 4));
    } catch (_) {
      try {
        return await query.get(const GetOptions(source: Source.cache));
      } catch (e) {
        rethrow;
      }
    }
  }

  Future<bool> _checkInternetQuick() async {
    if (kIsWeb) return true;
    try {
      final result = await InternetAddress.lookup('dns.google')
          .timeout(const Duration(seconds: 2));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> ensureDefaults() async {
    try {
      final topicsQuery = await _getWithFallback(_educationTopics);
      bool forceReSeedTopics = false;
      final hasVideosInTopics = topicsQuery.docs.any((doc) {
        final data = doc.data();
        final mediaList = data['mediaAssets'] as List<dynamic>? ?? const [];
        return mediaList.any((media) => media is Map && media['typeKey'] == 'video');
      });
      if (hasVideosInTopics && topicsQuery.docs.isNotEmpty) {
        final isOnline = await _checkInternetQuick();
        if (isOnline) {
          for (final doc in topicsQuery.docs) {
            await _educationTopics.doc(doc.id).delete().timeout(_operationTimeout);
          }
          forceReSeedTopics = true;
        }
      }

      final guidesQuery = await _getWithFallback(_guideSteps);
      final hasUpdatedGuides = guidesQuery.docs.any((doc) => doc.id == 'guide-7');
      if (!hasUpdatedGuides && guidesQuery.docs.isNotEmpty) {
        final isOnline = await _checkInternetQuick();
        if (isOnline) {
          for (final doc in guidesQuery.docs) {
            if (doc.id.startsWith('guide-')) {
              await _guideSteps.doc(doc.id).delete().timeout(_operationTimeout);
            }
          }
        }
      }

      final reminders = await _getWithFallback(_reminders.limit(1));
      final guides = await _getWithFallback(_guideSteps.limit(1));
      final topics = await _getWithFallback(_educationTopics.limit(1));
      
      if (topics.docs.isNotEmpty &&
          guides.docs.isNotEmpty &&
          reminders.docs.isNotEmpty &&
          !forceReSeedTopics) {
        return;
      }

      final isOnline = await _checkInternetQuick();
      if (isOnline) {
        final batch = _firestore.batch();
        if (topics.docs.isEmpty || forceReSeedTopics) {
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
        await batch.commit().timeout(_operationTimeout);
      }
    } catch (_) {
      // Ignore seeding errors in offline mode
    }
  }

  Future<List<EducationTopic>> getEducationTopics() async {
    try {
      final query = await _getWithFallback(_educationTopics);
      final items = query.docs
          .map((doc) => EducationTopic.fromJson(doc.data()))
          .toList(growable: false);
      return _sortEducationTopics(items);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.getEducationTopics SDK read failed: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      final items = await _getCollectionViaRest('education_topics');
      return _sortEducationTopics(
        items
            .map((item) => EducationTopic.fromJson(item))
            .toList(growable: false),
      );
    }
  }

  Future<List<GuideStep>> getGuideSteps() async {
    try {
      final query = await _getWithFallback(_guideSteps);
      final items = query.docs
          .map((doc) => GuideStep.fromJson(doc.data()))
          .toList(growable: false);
      return _sortGuideSteps(items);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.getGuideSteps SDK read failed: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      final items = await _getCollectionViaRest('guide_steps');
      return _sortGuideSteps(
        items.map((item) => GuideStep.fromJson(item)).toList(growable: false),
      );
    }
  }

  Future<List<ReminderItem>> getReminders() async {
    try {
      final query = await _getWithFallback(_reminders);
      return query.docs
          .map((doc) => ReminderItem.fromJson(doc.data()))
          .toList(growable: false);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.getReminders SDK read failed: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      final items = await _getCollectionViaRest('reminders');
      return items
          .map((item) => ReminderItem.fromJson(item))
          .toList(growable: false);
    }
  }

  Future<void> upsertEducationTopic(EducationTopic topic) async {
    if (_preferRestForWrites) {
      await _saveDocumentViaRest('education_topics', topic.id, topic.toJson());
      return;
    }
    try {
      await _educationTopics
          .doc(topic.id)
          .set(topic.toJson())
          .timeout(_operationTimeout);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.upsertEducationTopic SDK write failed for ${topic.id}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _saveDocumentViaRest('education_topics', topic.id, topic.toJson());
    }
  }

  Future<void> deleteEducationTopic(String id) async {
    if (_preferRestForWrites) {
      await _deleteDocumentViaRest('education_topics', id);
      return;
    }
    try {
      await _educationTopics.doc(id).delete().timeout(_operationTimeout);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.deleteEducationTopic SDK delete failed for $id: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _deleteDocumentViaRest('education_topics', id);
    }
  }

  Future<void> upsertGuideStep(GuideStep step) async {
    if (_preferRestForWrites) {
      await _saveDocumentViaRest('guide_steps', step.id, step.toJson());
      return;
    }
    try {
      await _guideSteps
          .doc(step.id)
          .set(step.toJson())
          .timeout(_operationTimeout);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.upsertGuideStep SDK write failed for ${step.id}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _saveDocumentViaRest('guide_steps', step.id, step.toJson());
    }
  }

  Future<void> deleteGuideStep(String id) async {
    if (_preferRestForWrites) {
      await _deleteDocumentViaRest('guide_steps', id);
      return;
    }
    try {
      await _guideSteps.doc(id).delete().timeout(_operationTimeout);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.deleteGuideStep SDK delete failed for $id: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _deleteDocumentViaRest('guide_steps', id);
    }
  }

  Future<void> upsertReminder(ReminderItem reminder) async {
    if (_preferRestForWrites) {
      await _saveDocumentViaRest('reminders', reminder.id, reminder.toJson());
      return;
    }
    try {
      await _reminders
          .doc(reminder.id)
          .set(reminder.toJson())
          .timeout(_operationTimeout);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.upsertReminder SDK write failed for ${reminder.id}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _saveDocumentViaRest('reminders', reminder.id, reminder.toJson());
    }
  }

  Future<void> deleteReminder(String id) async {
    if (_preferRestForWrites) {
      await _deleteDocumentViaRest('reminders', id);
      return;
    }
    try {
      await _reminders.doc(id).delete().timeout(_operationTimeout);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreContentService.deleteReminder SDK delete failed for $id: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _deleteDocumentViaRest('reminders', id);
    }
  }

  Future<List<Map<String, dynamic>>> _getCollectionViaRest(
    String collection,
  ) async {
    final token = await _currentToken();
    if (token == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
        message: 'Tidak ada token Firebase untuk fallback REST.',
      );
    }

    final client = HttpClient();
    try {
      final request = await client.getUrl(_collectionUri(collection));
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close().timeout(_operationTimeout);
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(_operationTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'rest-${response.statusCode}',
          message: body,
        );
      }

      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final documents = decoded['documents'] as List<dynamic>? ?? const [];
      return documents
          .whereType<Map<String, dynamic>>()
          .map((document) {
            final fields =
                document['fields'] as Map<String, dynamic>? ?? const {};
            return _decodeFirestoreMap(fields);
          })
          .toList(growable: false);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _saveDocumentViaRest(
    String collection,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    final token = await _currentToken();
    if (token == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
        message: 'Tidak ada token Firebase untuk fallback REST.',
      );
    }

    final client = HttpClient();
    try {
      final request = await client.patchUrl(
        _documentUri(collection, documentId),
      );
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.write(jsonEncode({'fields': _encodeFirestoreMap(data)}));
      final response = await request.close().timeout(_operationTimeout);
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(_operationTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'rest-${response.statusCode}',
          message: body,
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _deleteDocumentViaRest(
    String collection,
    String documentId,
  ) async {
    final token = await _currentToken();
    if (token == null) {
      throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
        message: 'Tidak ada token Firebase untuk fallback REST.',
      );
    }

    final client = HttpClient();
    try {
      final request = await client.deleteUrl(
        _documentUri(collection, documentId),
      );
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close().timeout(_operationTimeout);
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(_operationTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'rest-${response.statusCode}',
          message: body,
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<String?> _currentToken() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return null;
    }
    return currentUser.getIdToken();
  }

  Uri _collectionUri(String collection) {
    return Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$_projectId/databases/(default)/documents/$collection',
    );
  }

  Uri _documentUri(String collection, String documentId) {
    return Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$_projectId/databases/(default)/documents/$collection/$documentId',
    );
  }

  static Map<String, dynamic> _encodeFirestoreMap(Map<String, dynamic> data) {
    return data.map(
      (key, value) => MapEntry(key, _encodeFirestoreValue(value)),
    );
  }

  static Map<String, dynamic> _encodeFirestoreValue(Object? value) {
    if (value == null) {
      return {'nullValue': null};
    }
    if (value is String) {
      return {'stringValue': value};
    }
    if (value is bool) {
      return {'booleanValue': value};
    }
    if (value is int) {
      return {'integerValue': value.toString()};
    }
    if (value is double) {
      return {'doubleValue': value};
    }
    if (value is List) {
      return {
        'arrayValue': {'values': value.map(_encodeFirestoreValue).toList()},
      };
    }
    if (value is Map<String, dynamic>) {
      return {
        'mapValue': {'fields': _encodeFirestoreMap(value)},
      };
    }
    return {'stringValue': value.toString()};
  }

  static Map<String, dynamic> _decodeFirestoreMap(Map<String, dynamic> fields) {
    return fields.map(
      (key, value) =>
          MapEntry(key, _decodeFirestoreValue(value as Map<String, dynamic>)),
    );
  }

  static dynamic _decodeFirestoreValue(Map<String, dynamic> value) {
    if (value.containsKey('stringValue')) {
      return value['stringValue'];
    }
    if (value.containsKey('booleanValue')) {
      return value['booleanValue'];
    }
    if (value.containsKey('integerValue')) {
      return int.tryParse(value['integerValue'].toString());
    }
    if (value.containsKey('doubleValue')) {
      return (value['doubleValue'] as num).toDouble();
    }
    if (value.containsKey('nullValue')) {
      return null;
    }
    if (value.containsKey('arrayValue')) {
      final rawValues =
          (value['arrayValue'] as Map<String, dynamic>)['values']
              as List<dynamic>?;
      return rawValues == null
          ? <dynamic>[]
          : rawValues
                .map(
                  (item) => _decodeFirestoreValue(item as Map<String, dynamic>),
                )
                .toList(growable: false);
    }
    if (value.containsKey('mapValue')) {
      final fields =
          (value['mapValue'] as Map<String, dynamic>)['fields']
              as Map<String, dynamic>? ??
          const {};
      return _decodeFirestoreMap(fields);
    }
    return null;
  }

  static List<EducationTopic> _sortEducationTopics(List<EducationTopic> items) {
    const tabOrder = {'Pengertian': 0, 'Penyebab': 1, 'Tanda Gejala': 2};
    return [...items]..sort((a, b) {
      final left = tabOrder[a.tabLabel] ?? 99;
      final right = tabOrder[b.tabLabel] ?? 99;
      if (left != right) {
        return left.compareTo(right);
      }
      return a.title.compareTo(b.title);
    });
  }

  static List<GuideStep> _sortGuideSteps(List<GuideStep> items) {
    return [...items]..sort((a, b) => a.number.compareTo(b.number));
  }
}
