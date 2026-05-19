class IncidentRecord {
  const IncidentRecord({
    required this.childId,
    required this.childName,
    required this.date,
    required this.time,
    required this.duration,
    required this.temperature,
    required this.actions,
    required this.notes,
  });

  final String childId;
  final String childName;
  final String date;
  final String time;
  final String duration;
  final String temperature;
  final List<String> actions;
  final String notes;

  Map<String, dynamic> toJson() {
    return {
      'childId': childId,
      'childName': childName,
      'date': date,
      'time': time,
      'duration': duration,
      'temperature': temperature,
      'actions': actions,
      'notes': notes,
    };
  }

  factory IncidentRecord.fromJson(Map<String, dynamic> json) {
    return IncidentRecord(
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
    );
  }
}
