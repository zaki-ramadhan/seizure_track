import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../models/incident_record.dart';

class LocalCacheService {
  static const _userKey = 'app_user';
  static const _usersKey = 'app_users';
  static const _sessionKey = 'active_email';
  static const _sessionModeKey = 'active_session_mode';
  static const _incidentsKey = 'incident_records';
  static const _adminUserKey = 'admin_user';
  static const _diseasesKey = 'diseases';
  static const _educationTopicsKey = 'education_topics';
  static const _guideStepsKey = 'guide_steps';
  static const _remindersKey = 'reminders';
  static const _readReminderIdsKey = 'read_reminder_ids';
  static const _dismissedReminderIdsKey = 'dismissed_reminder_ids';
  static const _scheduleNotificationHistoryKey =
      'schedule_notification_history';
  static const _scheduleNotificationCursorKey = 'schedule_notification_cursor';
  static const _readIncidentRecordIdsKey = 'read_incident_record_ids';
  static const _skipSplashKey = 'skip_splash_screen';

  Future<AppUser?> getStoredUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.remove(_userKey);
      return null;
    }
  }

  Future<List<AppUser>> getStoredUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .map((item) => AppUser.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {
        await prefs.remove(_usersKey);
      }
    }

    final legacyUser = await getStoredUser();
    if (legacyUser == null) {
      return const [];
    }

    await _saveUsers([legacyUser]);
    return [legacyUser];
  }

  Future<AppUser?> getUserByEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await getStoredUsers();
    for (final user in users) {
      if (user.email.trim().toLowerCase() == normalizedEmail) {
        return user;
      }
    }
    return null;
  }

  Future<String?> getActiveEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionKey);
  }

  Future<String?> getActiveSessionMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionModeKey);
  }

  Future<AppUser?> getAdminUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_adminUserKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.remove(_adminUserKey);
      return null;
    }
  }

  Future<void> saveUser(AppUser user, {String? previousEmail}) async {
    final normalizedPreviousEmail = previousEmail?.trim().toLowerCase();
    final normalizedCurrentEmail = user.email.trim().toLowerCase();
    final users = await getStoredUsers();

    final updatedUsers = users.where((item) {
      final email = item.email.trim().toLowerCase();
      return email != normalizedCurrentEmail &&
          email != normalizedPreviousEmail;
    }).toList()..add(user);

    await _saveUsers(updatedUsers);
  }

  Future<void> saveActiveEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, email);
  }

  Future<void> saveActiveSessionMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionModeKey, mode);
  }

  Future<void> saveAdminUser(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_adminUserKey, jsonEncode(user.toJson()));
  }

  Future<void> clearActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    await prefs.remove(_sessionModeKey);
    await prefs.remove(_adminUserKey);
    await prefs.remove(_scheduleNotificationHistoryKey);
    await prefs.remove(_scheduleNotificationCursorKey);
    await prefs.remove(_readReminderIdsKey);
    await prefs.remove(_dismissedReminderIdsKey);
    await prefs.remove(_readIncidentRecordIdsKey);
  }

  Future<List<IncidentRecord>> getIncidentRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_incidentsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final records = decoded
          .map((item) => IncidentRecord.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
      final normalized = _normalizeIncidentRecords(records);
      if (_incidentRecordsNeedRewrite(records, normalized)) {
        await _writeIncidentRecords(normalized);
      }
      return normalized;
    } catch (_) {
      await prefs.remove(_incidentsKey);
      return const [];
    }
  }

  Future<List<IncidentRecord>> getIncidentRecordsByChildId(
    String childId,
  ) async {
    final records = await getIncidentRecords();
    return records
        .where((item) => item.childId == childId)
        .toList(growable: false);
  }

  Future<void> saveIncidentRecord(IncidentRecord record) async {
    final current = await getIncidentRecords();
    final normalizedRecord = _normalizeIncidentRecord(record);
    final existingIndex = current.indexWhere(
      (item) => item.id == normalizedRecord.id,
    );
    final nextRecords = current.toList(growable: true);
    if (existingIndex >= 0) {
      nextRecords[existingIndex] = normalizedRecord;
    } else {
      nextRecords.insert(0, normalizedRecord);
    }
    await _writeIncidentRecords(nextRecords);
  }

  Future<void> deleteIncidentRecord(String recordId) async {
    final current = await getIncidentRecords();
    final updated = current
        .where((item) => item.id != recordId)
        .toList(growable: false);
    await _writeIncidentRecords(updated);
    await _removeReadIncidentRecordIds([recordId]);
  }

  Future<List<Map<String, dynamic>>> getEducationTopicMaps() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeListMaps(prefs.getString(_educationTopicsKey));
  }

  Future<List<Map<String, dynamic>>> getDiseaseMaps() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeListMaps(prefs.getString(_diseasesKey));
  }

  Future<void> saveDiseaseMaps(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_diseasesKey, jsonEncode(items));
  }

  Future<void> saveEducationTopicMaps(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_educationTopicsKey, jsonEncode(items));
  }

  Future<List<Map<String, dynamic>>> getGuideStepMaps() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeListMaps(prefs.getString(_guideStepsKey));
  }

  Future<void> saveGuideStepMaps(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_guideStepsKey, jsonEncode(items));
  }

  Future<List<Map<String, dynamic>>> getReminderMaps() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeListMaps(prefs.getString(_remindersKey));
  }

  Future<void> saveReminderMaps(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_remindersKey, jsonEncode(items));
  }

  Future<List<String>> getReadReminderIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_readReminderIdsKey) ?? const [];
  }

  Future<List<Map<String, dynamic>>>
  getScheduleNotificationHistoryMaps() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeListMaps(prefs.getString(_scheduleNotificationHistoryKey));
  }

  Future<void> saveScheduleNotificationHistoryMaps(
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scheduleNotificationHistoryKey, jsonEncode(items));
  }

  Future<String?> getScheduleNotificationCursorIso() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_scheduleNotificationCursorKey);
  }

  Future<void> saveScheduleNotificationCursorIso(String iso) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scheduleNotificationCursorKey, iso);
  }

  Future<void> markReminderIdsRead(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_readReminderIdsKey) ?? const [];
    final merged = {...current, ...ids.where((item) => item.trim().isNotEmpty)};
    await prefs.setStringList(
      _readReminderIdsKey,
      merged.toList(growable: false),
    );
  }

  Future<int> getUnreadReminderCount(List<String> ids) async {
    final readIds = await getReadReminderIds();
    final readSet = readIds.toSet();
    return ids.where((item) => !readSet.contains(item)).length;
  }

  Future<List<String>> getDismissedReminderIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_dismissedReminderIdsKey) ?? const [];
  }

  Future<void> dismissReminderIds(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_dismissedReminderIdsKey) ?? const [];
    final merged = {...current, ...ids.where((item) => item.trim().isNotEmpty)};
    await prefs.setStringList(
      _dismissedReminderIdsKey,
      merged.toList(growable: false),
    );
  }

  Future<List<String>> getReadIncidentRecordIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_readIncidentRecordIdsKey) ?? const [];
  }

  Future<void> markIncidentRecordIdsRead(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_readIncidentRecordIdsKey) ?? const [];
    final merged = {...current, ...ids.where((item) => item.trim().isNotEmpty)};
    await prefs.setStringList(
      _readIncidentRecordIdsKey,
      merged.toList(growable: false),
    );
  }

  Future<int> getUnreadIncidentRecordCount(List<String> ids) async {
    final readIds = await getReadIncidentRecordIds();
    final readSet = readIds.toSet();
    return ids.where((item) => !readSet.contains(item)).length;
  }

  Future<bool> shouldSkipSplashScreen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_skipSplashKey) ?? false;
  }

  Future<void> setSkipSplashScreen(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_skipSplashKey, value);
  }

  Future<void> _saveUsers(List<AppUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedUsers = users
        .map((item) => item.toJson())
        .toList(growable: false);
    await prefs.setString(_usersKey, jsonEncode(encodedUsers));
    if (users.isNotEmpty) {
      await prefs.setString(_userKey, jsonEncode(users.last.toJson()));
    }
  }

  Future<void> _writeIncidentRecords(List<IncidentRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    final normalized = _normalizeIncidentRecords(records);
    final encoded = normalized
        .map((item) => item.toJson())
        .toList(growable: false);
    await prefs.setString(_incidentsKey, jsonEncode(encoded));
    final validIds = normalized
        .map((item) => item.id)
        .where((item) => item.trim().isNotEmpty)
        .toSet();
    final readIds = await getReadIncidentRecordIds();
    final normalizedReadIds = readIds
        .where((item) => validIds.contains(item))
        .toList(growable: false);
    await prefs.setStringList(_readIncidentRecordIdsKey, normalizedReadIds);
  }

  Future<void> _removeReadIncidentRecordIds(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_readIncidentRecordIdsKey) ?? const [];
    final blocked = ids.where((item) => item.trim().isNotEmpty).toSet();
    final next = current
        .where((item) => !blocked.contains(item))
        .toList(growable: false);
    await prefs.setStringList(_readIncidentRecordIdsKey, next);
  }

  List<IncidentRecord> _normalizeIncidentRecords(List<IncidentRecord> records) {
    return records
        .asMap()
        .entries
        .map((entry) => _normalizeIncidentRecord(entry.value, index: entry.key))
        .toList(growable: false);
  }

  IncidentRecord _normalizeIncidentRecord(IncidentRecord record, {int? index}) {
    final normalizedSchedules = record.relatedSchedules
        .where((item) => item.id.trim().isNotEmpty)
        .toList(growable: false);
    final normalizedIds = {
      ...record.relatedScheduleIds.where((item) => item.trim().isNotEmpty),
      ...normalizedSchedules.map((item) => item.id),
    }.toList(growable: false);
    final normalizedId = record.id.trim().isNotEmpty
        ? record.id
        : 'incident-record-${DateTime.now().microsecondsSinceEpoch}-${index ?? 0}';
    return record.copyWith(
      id: normalizedId,
      relatedScheduleIds: normalizedIds,
      relatedSchedules: normalizedSchedules,
    );
  }

  bool _incidentRecordsNeedRewrite(
    List<IncidentRecord> original,
    List<IncidentRecord> normalized,
  ) {
    if (original.length != normalized.length) {
      return true;
    }
    for (var index = 0; index < original.length; index++) {
      final left = original[index];
      final right = normalized[index];
      if (left.id != right.id ||
          left.relatedScheduleIds.length != right.relatedScheduleIds.length ||
          left.relatedSchedules.length != right.relatedSchedules.length) {
        return true;
      }
    }
    return false;
  }

  List<Map<String, dynamic>> _decodeListMaps(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
