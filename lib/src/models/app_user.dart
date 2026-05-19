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
    this.activeChildId,
  });

  final String uid;
  final String role;
  final String parentName;
  final String email;
  final String phone;
  final String address;
  final List<ChildProfile> childProfiles;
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
      'activeChildId': activeChildId,
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final childProfiles = _parseChildProfiles(json);
    final activeChildId = _asStringOrNull(json['activeChildId']);

    return AppUser(
      uid: _asStringOrNull(json['uid']) ?? '',
      role: _asStringOrNull(json['role']) ?? AppUserRole.user,
      parentName: _asStringOrNull(json['parentName']) ?? '',
      email: _asStringOrNull(json['email']) ?? '',
      phone: _asStringOrNull(json['phone']) ?? '',
      address: _asStringOrNull(json['address']) ?? '',
      childProfiles: childProfiles,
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
          .where((item) => item.id.trim().isNotEmpty || item.name.trim().isNotEmpty)
          .toList(growable: false);
      if (parsed.isNotEmpty) {
        return parsed;
      }
    }
    return _migrateLegacyChild(json);
  }

  static String? _asStringOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    return value.toString();
  }
}
