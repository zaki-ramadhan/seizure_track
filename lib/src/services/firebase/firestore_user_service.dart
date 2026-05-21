import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../models/app_user.dart';

class FirestoreUserService {
  FirestoreUserService(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');
  String get _projectId => _firestore.app.options.projectId;

  Future<AppUser?> getUserById(String uid) async {
    try {
      final snapshot = await _users
          .doc(uid)
          .get(const GetOptions(source: Source.server));
      if (!snapshot.exists) {
        return null;
      }
      return AppUser.fromJson(snapshot.data()!);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.getUserById failed for $uid: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      return _getUserByIdViaRest(uid);
    }
  }

  Future<AppUser?> getUserByEmail(String email) async {
    final query = await _users
        .where('email', isEqualTo: email.trim().toLowerCase())
        .limit(1)
        .get();
    if (query.docs.isEmpty) {
      return null;
    }
    return AppUser.fromJson(query.docs.first.data());
  }

  Future<List<AppUser>> getAllUsers() async {
    final query = await _users.get();
    return query.docs
        .map((doc) => AppUser.fromJson(doc.data()))
        .toList(growable: false);
  }

  Future<AppUser> saveUser(AppUser user) async {
    final normalized = user.copyWith(email: user.email.trim().toLowerCase());
    try {
      await _users.doc(normalized.uid).set(normalized.toJson());
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.saveUser SDK write failed for ${normalized.uid}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _saveUserViaRest(normalized);
    }
    return normalized;
  }

  Future<AppUser> upsertFromAuthUser(
    User authUser, {
    required String role,
    required String parentName,
    required String phone,
    required String address,
    List<ChildProfile> childProfiles = const [],
    String? activeChildId,
  }) async {
    AppUser? existing;
    try {
      existing = await getUserById(authUser.uid);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.upsertFromAuthUser initial read failed for ${authUser.uid}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
    final user =
        (existing ??
                AppUser(
                  uid: authUser.uid,
                  role: role,
                  parentName: parentName.trim(),
                  email: authUser.email?.trim().toLowerCase() ?? '',
                  phone: phone.trim(),
                  address: address.trim(),
                  childProfiles: childProfiles,
                  activeChildId: activeChildId,
                ))
            .copyWith(
              role: role,
              parentName: parentName.trim().isEmpty
                  ? existing?.parentName ?? ''
                  : parentName.trim(),
              email: authUser.email?.trim().toLowerCase() ?? '',
              phone: phone.trim().isEmpty
                  ? existing?.phone ?? ''
                  : phone.trim(),
              address: address.trim().isEmpty
                  ? existing?.address ?? ''
                  : address.trim(),
              childProfiles: childProfiles.isEmpty
                  ? existing?.childProfiles ?? const []
                  : childProfiles,
              activeChildId: activeChildId ?? existing?.activeChildId,
            );

    try {
      await _users.doc(user.uid).set(user.toJson(), SetOptions(merge: true));
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.upsertFromAuthUser SDK write failed for ${user.uid}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _saveUserViaRest(user);
    }
    try {
      return await getUserById(user.uid) ?? user;
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.upsertFromAuthUser verification read failed for ${user.uid}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      return user;
    }
  }

  Future<void> updateUser(AppUser user) async {
    try {
      await _users.doc(user.uid).set(user.toJson(), SetOptions(merge: true));
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.updateUser SDK write failed for ${user.uid}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _saveUserViaRest(user);
    }
  }

  Future<void> addDevicePushToken({
    required String uid,
    required String token,
  }) async {
    final normalizedToken = token.trim();
    if (normalizedToken.isEmpty) {
      return;
    }
    try {
      await _users.doc(uid).set({
        'devicePushTokens': FieldValue.arrayUnion([normalizedToken]),
        'devicePushTokenUpdatedAtIso': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.addDevicePushToken failed for $uid: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> removeDevicePushToken({
    required String uid,
    required String token,
  }) async {
    final normalizedToken = token.trim();
    if (normalizedToken.isEmpty) {
      return;
    }
    try {
      await _users.doc(uid).set({
        'devicePushTokens': FieldValue.arrayRemove([normalizedToken]),
        'devicePushTokenUpdatedAtIso': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'FirestoreUserService.removeDevicePushToken failed for $uid: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<AppUser?> _getUserByIdViaRest(String uid) async {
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
      final request = await client.getUrl(_documentUri(uid));
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close();
      final body = await utf8.decoder.bind(response).join();
      if (response.statusCode == HttpStatus.notFound) {
        return null;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'rest-${response.statusCode}',
          message: body,
        );
      }
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final fields = decoded['fields'] as Map<String, dynamic>? ?? const {};
      return AppUser.fromJson(_decodeFirestoreMap(fields));
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _saveUserViaRest(AppUser user) async {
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
      final request = await client.patchUrl(_documentUri(user.uid));
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.write(jsonEncode({'fields': _encodeFirestoreMap(user.toJson())}));
      final response = await request.close();
      final body = await utf8.decoder.bind(response).join();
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

  Uri _documentUri(String uid) {
    return Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$_projectId/databases/(default)/documents/users/$uid',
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
}
