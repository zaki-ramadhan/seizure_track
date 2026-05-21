import 'care_schedule.dart';

class AppUserRole {
  const AppUserRole._();

  static const user = 'user';
  static const admin = 'admin';
}

class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    this.birthDate = '12 Mei 2021',
    this.gender = 'Perempuan',
    this.allergyHistory = 'Tidak ada',
  });

  final String id;
  final String name;
  final String birthDate;
  final String gender;
  final String allergyHistory;

  ChildProfile copyWith({
    String? id,
    String? name,
    String? birthDate,
    String? gender,
    String? allergyHistory,
  }) {
    return ChildProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      allergyHistory: allergyHistory ?? this.allergyHistory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'birthDate': birthDate,
      'gender': gender,
      'allergyHistory': allergyHistory,
    };
  }

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    return ChildProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      birthDate: json['birthDate'] as String? ?? '12 Mei 2021',
      gender: json['gender'] as String? ?? 'Perempuan',
      allergyHistory: json['allergyHistory'] as String? ?? 'Tidak ada',
    );
  }
}

class AppUser {
  static const _sentinel = Object();

  const AppUser({
    required this.uid,
    required this.role,
    required this.parentName,
    required this.email,
    required this.phone,
    required this.address,
    this.childProfiles = const [],
    this.careSchedules = const [],
    this.devicePushTokens = const [],
    this.devicePushTokenUpdatedAtIso = '',
    this.activeChildId,
  });

  final String uid;
  final String role;
  final String parentName;
  final String email;
  final String phone;
  final String address;
  final List<ChildProfile> childProfiles;
  final List<CareSchedule> careSchedules;
  final List<String> devicePushTokens;
  final String devicePushTokenUpdatedAtIso;
  final String? activeChildId;

  bool get isAdmin => role == AppUserRole.admin;

  ChildProfile? get activeChild {
    if (childProfiles.isEmpty) {
      return null;
    }
    for (final child in childProfiles) {
      if (child.id == activeChildId) {
        return child;
      }
    }
    return childProfiles.first;
  }

  AppUser copyWith({
    String? uid,
    String? role,
    String? parentName,
    String? email,
    String? phone,
    String? address,
    List<ChildProfile>? childProfiles,
    List<CareSchedule>? careSchedules,
    List<String>? devicePushTokens,
    String? devicePushTokenUpdatedAtIso,
    Object? activeChildId = _sentinel,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      role: role ?? this.role,
      parentName: parentName ?? this.parentName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      childProfiles: childProfiles ?? this.childProfiles,
      careSchedules: careSchedules ?? this.careSchedules,
      devicePushTokens: devicePushTokens ?? this.devicePushTokens,
      devicePushTokenUpdatedAtIso:
          devicePushTokenUpdatedAtIso ?? this.devicePushTokenUpdatedAtIso,
      activeChildId: identical(activeChildId, _sentinel)
          ? this.activeChildId
          : activeChildId as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'role': role,
      'parentName': parentName,
      'email': email,
      'phone': phone,
      'address': address,
      'childProfiles': childProfiles.map((item) => item.toJson()).toList(),
      'careSchedules': careSchedules.map((item) => item.toJson()).toList(),
      'devicePushTokens': devicePushTokens,
      'devicePushTokenUpdatedAtIso': devicePushTokenUpdatedAtIso,
      'activeChildId': activeChildId,
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final childProfiles = _parseChildProfiles(json);
    final careSchedules = _parseCareSchedules(json);
    final activeChildId = _asStringOrNull(json['activeChildId']);

    return AppUser(
      uid: _asStringOrNull(json['uid']) ?? '',
      role: _asStringOrNull(json['role']) ?? AppUserRole.user,
      parentName: _asStringOrNull(json['parentName']) ?? '',
      email: _asStringOrNull(json['email']) ?? '',
      phone: _asStringOrNull(json['phone']) ?? '',
      address: _asStringOrNull(json['address']) ?? '',
      childProfiles: childProfiles,
      careSchedules: careSchedules
          .where((item) {
            return childProfiles.any((child) => child.id == item.childId);
          })
          .toList(growable: false),
      devicePushTokens: _parseStringList(json['devicePushTokens']),
      devicePushTokenUpdatedAtIso:
          _asStringOrNull(json['devicePushTokenUpdatedAtIso']) ?? '',
      activeChildId: childProfiles.any((item) => item.id == activeChildId)
          ? activeChildId
          : childProfiles.isEmpty
          ? null
          : childProfiles.first.id,
    );
  }

  static List<ChildProfile> _migrateLegacyChild(Map<String, dynamic> json) {
    final legacyName = (_asStringOrNull(json['childName']) ?? '').trim();
    if (legacyName.isEmpty || legacyName == '-') {
      return const [];
    }
    return [
      ChildProfile(
        id: 'child-legacy',
        name: legacyName,
        birthDate: _asStringOrNull(json['childBirthDate']) ?? '12 Mei 2021',
        gender: _asStringOrNull(json['childGender']) ?? 'Perempuan',
        allergyHistory:
            _asStringOrNull(json['childAllergyHistory']) ?? 'Tidak ada',
      ),
    ];
  }

  static List<ChildProfile> _parseChildProfiles(Map<String, dynamic> json) {
    final rawChildren = json['childProfiles'];
    if (rawChildren is List) {
      final parsed = rawChildren
          .whereType<Map>()
          .map(
            (item) => ChildProfile.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .where(
            (item) => item.id.trim().isNotEmpty || item.name.trim().isNotEmpty,
          )
          .toList(growable: false);
      if (parsed.isNotEmpty) {
        return parsed;
      }
    }
    return _migrateLegacyChild(json);
  }

  static List<CareSchedule> _parseCareSchedules(Map<String, dynamic> json) {
    final rawSchedules = json['careSchedules'];
    if (rawSchedules is! List) {
      return const [];
    }
    return rawSchedules
        .whereType<Map>()
        .map(
          (item) => CareSchedule.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .where((item) => item.id.trim().isNotEmpty)
        .toList(growable: false);
  }

  static String? _asStringOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    return value.toString();
  }

  static List<String> _parseStringList(Object? value) {
    if (value is! List) {
      return const [];
    }
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
