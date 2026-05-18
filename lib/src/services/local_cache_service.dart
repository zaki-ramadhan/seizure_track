import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../models/incident_record.dart';

class LocalCacheService {
  static const _userKey = 'app_user';
  static const _usersKey = 'app_users';
  static const _sessionKey = 'active_email';
  static const _incidentsKey = 'incident_records';

  Future<AppUser?> getStoredUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<List<AppUser>> getStoredUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => AppUser.fromJson(item as Map<String, dynamic>))
          .toList();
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

  Future<void> clearActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<List<IncidentRecord>> getIncidentRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_incidentsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => IncidentRecord.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveIncidentRecord(IncidentRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getIncidentRecords();
    final updated = [
      record,
      ...current,
    ].map((item) => item.toJson()).toList(growable: false);
    await prefs.setString(_incidentsKey, jsonEncode(updated));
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
}
