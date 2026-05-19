class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    this.diseaseIds = const [],
    this.birthDate = '12 Mei 2021',
    this.gender = 'Perempuan',
    this.allergyHistory = 'Tidak ada',
  });

  final String id;
  final String name;
  final List<String> diseaseIds;
  final String birthDate;
  final String gender;
  final String allergyHistory;

  ChildProfile copyWith({
    String? id,
    String? name,
    List<String>? diseaseIds,
    String? birthDate,
    String? gender,
    String? allergyHistory,
  }) {
    return ChildProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      diseaseIds: diseaseIds ?? this.diseaseIds,
      birthDate: birthDate ?? this.birthDate,
      gender: gender ?? this.gender,
      allergyHistory: allergyHistory ?? this.allergyHistory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'diseaseIds': diseaseIds,
      'birthDate': birthDate,
      'gender': gender,
      'allergyHistory': allergyHistory,
    };
  }

  factory ChildProfile.fromJson(Map<String, dynamic> json) {
    return ChildProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      diseaseIds: (json['diseaseIds'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      birthDate: json['birthDate'] as String? ?? '12 Mei 2021',
      gender: json['gender'] as String? ?? 'Perempuan',
      allergyHistory: json['allergyHistory'] as String? ?? 'Tidak ada',
    );
  }
}

class AppUser {
  static const _sentinel = Object();

  const AppUser({
    required this.parentName,
    required this.email,
    required this.password,
    required this.phone,
    required this.address,
    this.childProfiles = const [],
    this.activeChildId,
  });

  final String parentName;
  final String email;
  final String password;
  final String phone;
  final String address;
  final List<ChildProfile> childProfiles;
  final String? activeChildId;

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
    String? parentName,
    String? email,
    String? password,
    String? phone,
    String? address,
    List<ChildProfile>? childProfiles,
    Object? activeChildId = _sentinel,
  }) {
    return AppUser(
      parentName: parentName ?? this.parentName,
      email: email ?? this.email,
      password: password ?? this.password,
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
      'parentName': parentName,
      'email': email,
      'password': password,
      'phone': phone,
      'address': address,
      'childProfiles': childProfiles.map((item) => item.toJson()).toList(),
      'activeChildId': activeChildId,
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['childProfiles'] as List<dynamic>?;
    final childProfiles = rawChildren == null || rawChildren.isEmpty
        ? _migrateLegacyChild(json)
        : rawChildren
              .map((item) => ChildProfile.fromJson(item as Map<String, dynamic>))
              .toList();
    final activeChildId = json['activeChildId'] as String?;

    return AppUser(
      parentName: json['parentName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      password: json['password'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      childProfiles: childProfiles,
      activeChildId: childProfiles.any((item) => item.id == activeChildId)
          ? activeChildId
          : childProfiles.isEmpty
          ? null
          : childProfiles.first.id,
    );
  }

  static List<ChildProfile> _migrateLegacyChild(Map<String, dynamic> json) {
    final legacyName = (json['childName'] as String? ?? '').trim();
    if (legacyName.isEmpty || legacyName == '-') {
      return const [];
    }
    return [
      ChildProfile(
        id: 'child-legacy',
        name: legacyName,
        diseaseIds: (json['childDiseaseIds'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
        birthDate: json['childBirthDate'] as String? ?? '12 Mei 2021',
        gender: json['childGender'] as String? ?? 'Perempuan',
        allergyHistory: json['childAllergyHistory'] as String? ?? 'Tidak ada',
      ),
    ];
  }
}
