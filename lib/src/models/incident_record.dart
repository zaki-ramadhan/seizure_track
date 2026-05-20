import 'care_schedule.dart';

class IncidentRecord {
  const IncidentRecord({
    required this.id,
    required this.childId,
    required this.childName,
    required this.date,
    required this.time,
    required this.duration,
    required this.temperature,
    required this.actions,
    required this.notes,
    this.relatedScheduleIds = const [],
    this.relatedSchedules = const [],
  });

  final String id;
  final String childId;
  final String childName;
  final String date;
  final String time;
  final String duration;
  final String temperature;
  final List<String> actions;
  final String notes;
  final List<String> relatedScheduleIds;
  final List<CareSchedule> relatedSchedules;

  IncidentRecord copyWith({
    String? id,
    String? childId,
    String? childName,
    String? date,
    String? time,
    String? duration,
    String? temperature,
    List<String>? actions,
    String? notes,
    List<String>? relatedScheduleIds,
    List<CareSchedule>? relatedSchedules,
  }) {
    return IncidentRecord(
      id: id ?? this.id,
      childId: childId ?? this.childId,
      childName: childName ?? this.childName,
      date: date ?? this.date,
      time: time ?? this.time,
      duration: duration ?? this.duration,
      temperature: temperature ?? this.temperature,
      actions: actions ?? this.actions,
      notes: notes ?? this.notes,
      relatedScheduleIds: relatedScheduleIds ?? this.relatedScheduleIds,
      relatedSchedules: relatedSchedules ?? this.relatedSchedules,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'childId': childId,
      'childName': childName,
      'date': date,
      'time': time,
      'duration': duration,
      'temperature': temperature,
      'actions': actions,
      'notes': notes,
      'relatedScheduleIds': relatedScheduleIds,
      'relatedSchedules': relatedSchedules
          .map((item) => item.toJson())
          .toList(growable: false),
    };
  }

  factory IncidentRecord.fromJson(Map<String, dynamic> json) {
    final parsedRelatedSchedules =
        (json['relatedSchedules'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map(
              (item) => CareSchedule.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList(growable: false);
    return IncidentRecord(
      id: json['id'] as String? ?? '',
      childId: json['childId'] as String? ?? '',
      childName: json['childName'] as String? ?? '',
      date: json['date'] as String? ?? '',
      time: json['time'] as String? ?? '',
      duration: json['duration'] as String? ?? '',
      temperature: json['temperature'] as String? ?? '',
      actions: (json['actions'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      notes: json['notes'] as String? ?? '',
      relatedScheduleIds:
          (json['relatedScheduleIds'] as List<dynamic>? ?? const [])
              .map((item) => item.toString())
              .where((item) => item.trim().isNotEmpty)
              .toList(),
      relatedSchedules: parsedRelatedSchedules,
    );
  }
}
