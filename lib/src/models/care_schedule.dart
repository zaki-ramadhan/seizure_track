class CareScheduleTypeCatalog {
  const CareScheduleTypeCatalog._();

  static const medicine = 'medicine';
  static const checkup = 'checkup';

  static const values = <String>[medicine, checkup];
}

class CareSchedule {
  const CareSchedule({
    required this.id,
    required this.childId,
    required this.typeKey,
    this.title = '',
    this.medicineName = '',
    this.brandName = '',
    this.dosage = '',
    this.timesPerDay = 0,
    this.reminderTimes = const [],
    this.scheduledAtIso = '',
    this.repeatStartDateIso = '',
    this.repeatEndDateIso = '',
    this.notes = '',
  });

  final String id;
  final String childId;
  final String typeKey;
  final String title;
  final String medicineName;
  final String brandName;
  final String dosage;
  final int timesPerDay;
  final List<String> reminderTimes;
  final String scheduledAtIso;
  final String repeatStartDateIso;
  final String repeatEndDateIso;
  final String notes;

  bool get isMedicine => typeKey == CareScheduleTypeCatalog.medicine;
  bool get isCheckup => typeKey == CareScheduleTypeCatalog.checkup;

  String get primaryLabel => isMedicine ? medicineName : title;
  String get displayPrimaryLabel => _capitalizeFirst(primaryLabel);
  String get displayMedicineName => _capitalizeFirst(medicineName);
  String get displayBrandName => _capitalizeFirst(brandName);
  String get displayTitle => _capitalizeFirst(title);
  String get displayNotes => _capitalizeFirst(notes);

  DateTime? get scheduledAt {
    if (scheduledAtIso.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(scheduledAtIso);
  }

  DateTime? get repeatStartDate {
    if (repeatStartDateIso.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(repeatStartDateIso);
  }

  DateTime? get repeatEndDate {
    if (repeatEndDateIso.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(repeatEndDateIso);
  }

  CareSchedule copyWith({
    String? id,
    String? childId,
    String? typeKey,
    String? title,
    String? medicineName,
    String? brandName,
    String? dosage,
    int? timesPerDay,
    List<String>? reminderTimes,
    String? scheduledAtIso,
    String? repeatStartDateIso,
    String? repeatEndDateIso,
    String? notes,
  }) {
    return CareSchedule(
      id: id ?? this.id,
      childId: childId ?? this.childId,
      typeKey: typeKey ?? this.typeKey,
      title: title ?? this.title,
      medicineName: medicineName ?? this.medicineName,
      brandName: brandName ?? this.brandName,
      dosage: dosage ?? this.dosage,
      timesPerDay: timesPerDay ?? this.timesPerDay,
      reminderTimes: reminderTimes ?? this.reminderTimes,
      scheduledAtIso: scheduledAtIso ?? this.scheduledAtIso,
      repeatStartDateIso: repeatStartDateIso ?? this.repeatStartDateIso,
      repeatEndDateIso: repeatEndDateIso ?? this.repeatEndDateIso,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'childId': childId,
      'typeKey': typeKey,
      'title': title,
      'medicineName': medicineName,
      'brandName': brandName,
      'dosage': dosage,
      'timesPerDay': timesPerDay,
      'reminderTimes': reminderTimes,
      'scheduledAtIso': scheduledAtIso,
      'repeatStartDateIso': repeatStartDateIso,
      'repeatEndDateIso': repeatEndDateIso,
      'notes': notes,
    };
  }

  factory CareSchedule.fromJson(Map<String, dynamic> json) {
    return CareSchedule(
      id: json['id'] as String? ?? '',
      childId: json['childId'] as String? ?? '',
      typeKey: json['typeKey'] as String? ?? CareScheduleTypeCatalog.checkup,
      title: json['title'] as String? ?? '',
      medicineName: json['medicineName'] as String? ?? '',
      brandName: json['brandName'] as String? ?? '',
      dosage: json['dosage'] as String? ?? '',
      timesPerDay: _asInt(json['timesPerDay']),
      reminderTimes: (json['reminderTimes'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList(growable: false),
      scheduledAtIso: json['scheduledAtIso'] as String? ?? '',
      repeatStartDateIso: json['repeatStartDateIso'] as String? ?? '',
      repeatEndDateIso: json['repeatEndDateIso'] as String? ?? '',
      notes: json['notes'] as String? ?? '',
    );
  }

  static int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _capitalizeFirst(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}
