class AppUser {
  const AppUser({
    required this.parentName,
    required this.email,
    required this.password,
    required this.childName,
    required this.phone,
    required this.address,
    this.childBirthDate = '12 Mei 2021',
    this.childGender = 'Perempuan',
    this.childAllergyHistory = 'Tidak ada',
  });

  final String parentName;
  final String email;
  final String password;
  final String childName;
  final String phone;
  final String address;
  final String childBirthDate;
  final String childGender;
  final String childAllergyHistory;

  AppUser copyWith({
    String? parentName,
    String? email,
    String? password,
    String? childName,
    String? phone,
    String? address,
    String? childBirthDate,
    String? childGender,
    String? childAllergyHistory,
  }) {
    return AppUser(
      parentName: parentName ?? this.parentName,
      email: email ?? this.email,
      password: password ?? this.password,
      childName: childName ?? this.childName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      childBirthDate: childBirthDate ?? this.childBirthDate,
      childGender: childGender ?? this.childGender,
      childAllergyHistory: childAllergyHistory ?? this.childAllergyHistory,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'parentName': parentName,
      'email': email,
      'password': password,
      'childName': childName,
      'phone': phone,
      'address': address,
      'childBirthDate': childBirthDate,
      'childGender': childGender,
      'childAllergyHistory': childAllergyHistory,
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      parentName: json['parentName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      password: json['password'] as String? ?? '',
      childName: json['childName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      childBirthDate: json['childBirthDate'] as String? ?? '12 Mei 2021',
      childGender: json['childGender'] as String? ?? 'Perempuan',
      childAllergyHistory:
          json['childAllergyHistory'] as String? ?? 'Tidak ada',
    );
  }
}
