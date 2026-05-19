import 'package:flutter/material.dart';

class FeatureItem {
  const FeatureItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.routeName,
    required this.tint,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String routeName;
  final Color tint;
}

class DiseaseProfile {
  const DiseaseProfile({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.iconKey,
  });

  final String id;
  final String name;
  final String subtitle;
  final String iconKey;

  IconData get icon => AppIconCatalog.iconFor(iconKey);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'subtitle': subtitle,
      'iconKey': iconKey,
    };
  }

  factory DiseaseProfile.fromJson(Map<String, dynamic> json) {
    return DiseaseProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'disease_febrile',
    );
  }
}

class EducationTopic {
  const EducationTopic({
    required this.id,
    required this.diseaseId,
    required this.tabLabel,
    required this.title,
    required this.description,
    required this.highlightTitle,
    required this.bullets,
  });

  final String id;
  final String diseaseId;
  final String tabLabel;
  final String title;
  final String description;
  final String highlightTitle;
  final List<String> bullets;

  EducationTopic copyWith({
    String? id,
    String? diseaseId,
    String? tabLabel,
    String? title,
    String? description,
    String? highlightTitle,
    List<String>? bullets,
  }) {
    return EducationTopic(
      id: id ?? this.id,
      diseaseId: diseaseId ?? this.diseaseId,
      tabLabel: tabLabel ?? this.tabLabel,
      title: title ?? this.title,
      description: description ?? this.description,
      highlightTitle: highlightTitle ?? this.highlightTitle,
      bullets: bullets ?? this.bullets,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'diseaseId': diseaseId,
      'tabLabel': tabLabel,
      'title': title,
      'description': description,
      'highlightTitle': highlightTitle,
      'bullets': bullets,
    };
  }

  factory EducationTopic.fromJson(Map<String, dynamic> json) {
    return EducationTopic(
      id: json['id'] as String? ?? '',
      diseaseId: json['diseaseId'] as String? ?? 'febrile-seizure',
      tabLabel: json['tabLabel'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      highlightTitle: json['highlightTitle'] as String? ?? '',
      bullets: (json['bullets'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class GuideStep {
  const GuideStep({
    required this.id,
    required this.diseaseId,
    required this.number,
    required this.title,
    required this.description,
    required this.iconKey,
  });

  final String id;
  final String diseaseId;
  final int number;
  final String title;
  final String description;
  final String iconKey;

  IconData get icon => AppIconCatalog.iconFor(iconKey);

  GuideStep copyWith({
    String? id,
    String? diseaseId,
    int? number,
    String? title,
    String? description,
    String? iconKey,
  }) {
    return GuideStep(
      id: id ?? this.id,
      diseaseId: diseaseId ?? this.diseaseId,
      number: number ?? this.number,
      title: title ?? this.title,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'diseaseId': diseaseId,
      'number': number,
      'title': title,
      'description': description,
      'iconKey': iconKey,
    };
  }

  factory GuideStep.fromJson(Map<String, dynamic> json) {
    return GuideStep(
      id: json['id'] as String? ?? '',
      diseaseId: json['diseaseId'] as String? ?? 'febrile-seizure',
      number: json['number'] as int? ?? 1,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'guide_calm',
    );
  }
}

class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.diseaseId,
    required this.title,
    required this.description,
    required this.timeLabel,
    required this.statusLabel,
    required this.iconKey,
  });

  final String id;
  final String diseaseId;
  final String title;
  final String description;
  final String timeLabel;
  final String statusLabel;
  final String iconKey;

  IconData get icon => AppIconCatalog.iconFor(iconKey);

  ReminderItem copyWith({
    String? id,
    String? diseaseId,
    String? title,
    String? description,
    String? timeLabel,
    String? statusLabel,
    String? iconKey,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      diseaseId: diseaseId ?? this.diseaseId,
      title: title ?? this.title,
      description: description ?? this.description,
      timeLabel: timeLabel ?? this.timeLabel,
      statusLabel: statusLabel ?? this.statusLabel,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'diseaseId': diseaseId,
      'title': title,
      'description': description,
      'timeLabel': timeLabel,
      'statusLabel': statusLabel,
      'iconKey': iconKey,
    };
  }

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: json['id'] as String? ?? '',
      diseaseId: json['diseaseId'] as String? ?? 'febrile-seizure',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      statusLabel: json['statusLabel'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'reminder_info',
    );
  }
}

class AppContentDefaults {
  const AppContentDefaults._();

  static const diseases = <DiseaseProfile>[
    DiseaseProfile(
      id: 'febrile-seizure',
      name: 'Kejang Demam',
      subtitle: 'Respon awal saat anak kejang disertai demam.',
      iconKey: 'disease_febrile',
    ),
    DiseaseProfile(
      id: 'high-fever',
      name: 'Demam Tinggi',
      subtitle: 'Pemantauan suhu, cairan, dan tanda bahaya.',
      iconKey: 'disease_fever',
    ),
  ];

  static const educationTopics = <EducationTopic>[
    EducationTopic(
      id: 'topic-definition-seizure',
      diseaseId: 'febrile-seizure',
      tabLabel: 'Pengertian',
      title: 'Apa itu kejang demam?',
      description:
          'Kejang demam adalah kejang yang muncul ketika suhu tubuh anak meningkat akibat demam, umumnya pada usia balita.',
      highlightTitle: 'Hal yang perlu diketahui',
      bullets: [
        'Sering terjadi pada anak usia 6 bulan sampai 5 tahun.',
        'Tidak selalu menandakan epilepsi.',
        'Pemantauan suhu dan durasi kejadian sangat penting.',
      ],
    ),
    EducationTopic(
      id: 'topic-cause-seizure',
      diseaseId: 'febrile-seizure',
      tabLabel: 'Penyebab',
      title: 'Apa pemicu yang sering muncul?',
      description:
          'Kenaikan suhu tubuh yang cepat lebih sering memicu kejang dibanding angka suhu tertentu saja.',
      highlightTitle: 'Pemicu umum',
      bullets: [
        'Infeksi virus atau bakteri yang menyebabkan demam.',
        'Respons tubuh setelah imunisasi tertentu.',
        'Riwayat keluarga dengan kejang demam.',
      ],
    ),
    EducationTopic(
      id: 'topic-symptom-seizure',
      diseaseId: 'febrile-seizure',
      tabLabel: 'Tanda Gejala',
      title: 'Tanda yang perlu diwaspadai',
      description:
          'Anak bisa tampak kaku, mata mendelik, tubuh bergetar, atau tidak responsif untuk beberapa saat.',
      highlightTitle: 'Segera cari bantuan bila',
      bullets: [
        'Kejang berlangsung lebih dari 5 menit.',
        'Anak sulit bernapas atau membiru.',
        'Kejang berulang dalam 24 jam.',
      ],
    ),
    EducationTopic(
      id: 'topic-definition-fever',
      diseaseId: 'high-fever',
      tabLabel: 'Pengertian',
      title: 'Apa itu demam tinggi pada anak?',
      description:
          'Demam tinggi adalah kondisi ketika suhu tubuh anak meningkat di atas normal dan perlu dipantau dengan teliti.',
      highlightTitle: 'Dasar yang perlu dipahami',
      bullets: [
        'Demam adalah tanda tubuh sedang melawan infeksi.',
        'Anak bisa tampak lemas, rewel, atau kehilangan nafsu makan.',
        'Pemantauan suhu berkala membantu menentukan langkah berikutnya.',
      ],
    ),
    EducationTopic(
      id: 'topic-cause-fever',
      diseaseId: 'high-fever',
      tabLabel: 'Penyebab',
      title: 'Penyebab demam tinggi yang umum',
      description:
          'Demam tinggi pada anak sering dipicu oleh infeksi virus, bakteri, atau reaksi tubuh terhadap kondisi tertentu.',
      highlightTitle: 'Penyebab yang sering ditemukan',
      bullets: [
        'Infeksi saluran napas atas.',
        'Infeksi tenggorokan atau telinga.',
        'Kurang cairan saat anak sedang sakit.',
      ],
    ),
    EducationTopic(
      id: 'topic-symptom-fever',
      diseaseId: 'high-fever',
      tabLabel: 'Tanda Gejala',
      title: 'Tanda demam tinggi yang perlu diawasi',
      description:
          'Selain tubuh terasa panas, anak dapat tampak menggigil, lemah, dan lebih banyak tidur dari biasanya.',
      highlightTitle: 'Tanda bahaya',
      bullets: [
        'Anak sulit dibangunkan.',
        'Muntah berulang dan tidak mau minum.',
        'Suhu tetap sangat tinggi setelah penanganan awal.',
      ],
    ),
  ];

  static const guideSteps = <GuideStep>[
    GuideStep(
      id: 'guide-1-seizure',
      diseaseId: 'febrile-seizure',
      number: 1,
      title: 'Tetap tenang dan amankan area',
      description:
          'Pindahkan benda keras atau tajam di sekitar anak agar tidak menambah risiko cedera.',
      iconKey: 'guide_calm',
    ),
    GuideStep(
      id: 'guide-2-seizure',
      diseaseId: 'febrile-seizure',
      number: 2,
      title: 'Posisikan anak miring ke samping',
      description:
          'Recovery position membantu menjaga jalan napas tetap terbuka saat anak tidak sepenuhnya sadar.',
      iconKey: 'guide_position',
    ),
    GuideStep(
      id: 'guide-3-seizure',
      diseaseId: 'febrile-seizure',
      number: 3,
      title: 'Longgarkan pakaian yang ketat',
      description:
          'Terutama di sekitar leher agar pernapasan tidak terganggu dan anak lebih nyaman.',
      iconKey: 'guide_clothes',
    ),
    GuideStep(
      id: 'guide-4-seizure',
      diseaseId: 'febrile-seizure',
      number: 4,
      title: 'Jangan masukkan apa pun ke mulut',
      description:
          'Hindari sendok, jari, atau obat oral saat kejang masih berlangsung karena bisa melukai.',
      iconKey: 'guide_warning',
    ),
    GuideStep(
      id: 'guide-5-seizure',
      diseaseId: 'febrile-seizure',
      number: 5,
      title: 'Catat durasi dan gejala',
      description:
          'Setelah kejang selesai, simpan waktu mulai, durasi, suhu tubuh, dan tindakan yang sudah dilakukan.',
      iconKey: 'guide_timer',
    ),
    GuideStep(
      id: 'guide-1-fever',
      diseaseId: 'high-fever',
      number: 1,
      title: 'Ukur suhu tubuh anak',
      description:
          'Gunakan termometer untuk memastikan suhu dan memantau perubahan selama anak demam.',
      iconKey: 'guide_timer',
    ),
    GuideStep(
      id: 'guide-2-fever',
      diseaseId: 'high-fever',
      number: 2,
      title: 'Berikan cairan lebih sering',
      description:
          'Pastikan anak minum sedikit demi sedikit agar tidak kekurangan cairan.',
      iconKey: 'guide_calm',
    ),
    GuideStep(
      id: 'guide-3-fever',
      diseaseId: 'high-fever',
      number: 3,
      title: 'Kenakan pakaian yang tipis',
      description:
          'Pakaian yang nyaman membantu anak tidak merasa terlalu panas.',
      iconKey: 'guide_clothes',
    ),
    GuideStep(
      id: 'guide-4-fever',
      diseaseId: 'high-fever',
      number: 4,
      title: 'Pantau tanda bahaya',
      description:
          'Segera cari bantuan bila anak tampak sangat lemah, sesak, atau tidak mau minum sama sekali.',
      iconKey: 'guide_warning',
    ),
  ];

  static const reminders = <ReminderItem>[
    ReminderItem(
      id: 'reminder-medicine-seizure',
      diseaseId: 'febrile-seizure',
      title: 'Obat Penurun Panas',
      description: 'Paracetamol sesuai arahan dokter.',
      timeLabel: 'Jam 10:00',
      statusLabel: 'Sudah',
      iconKey: 'reminder_medicine',
    ),
    ReminderItem(
      id: 'reminder-doctor-seizure',
      diseaseId: 'febrile-seizure',
      title: 'Kontrol ke Dokter',
      description: 'Jadwal kontrol rutin dan evaluasi gejala kejang demam.',
      timeLabel: '15 Mei 2026',
      statusLabel: 'Belum',
      iconKey: 'reminder_doctor',
    ),
    ReminderItem(
      id: 'reminder-tip-seizure',
      diseaseId: 'febrile-seizure',
      title: 'Tips Harian',
      description: 'Simpan catatan suhu tubuh dan durasi kejadian bila kejang muncul kembali.',
      timeLabel: 'Baca sekarang',
      statusLabel: 'Info',
      iconKey: 'reminder_info',
    ),
    ReminderItem(
      id: 'reminder-temperature-fever',
      diseaseId: 'high-fever',
      title: 'Cek Suhu Tubuh',
      description: 'Ukur suhu tubuh anak setiap beberapa jam selama demam tinggi.',
      timeLabel: 'Jam 14:00',
      statusLabel: 'Belum',
      iconKey: 'reminder_temperature',
    ),
    ReminderItem(
      id: 'reminder-water-fever',
      diseaseId: 'high-fever',
      title: 'Tips Cairan',
      description: 'Berikan air putih atau oralit sedikit demi sedikit agar anak tetap terhidrasi.',
      timeLabel: 'Baca sekarang',
      statusLabel: 'Info',
      iconKey: 'reminder_info',
    ),
  ];
}

class IconOption {
  const IconOption({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

class AppIconCatalog {
  const AppIconCatalog._();

  static const guideOptions = <IconOption>[
    IconOption(
      key: 'guide_calm',
      label: 'Tenang',
      icon: Icons.self_improvement_rounded,
    ),
    IconOption(
      key: 'guide_position',
      label: 'Posisi',
      icon: Icons.screen_rotation_alt_rounded,
    ),
    IconOption(
      key: 'guide_clothes',
      label: 'Pakaian',
      icon: Icons.checkroom_rounded,
    ),
    IconOption(
      key: 'guide_warning',
      label: 'Peringatan',
      icon: Icons.do_not_disturb_alt_rounded,
    ),
    IconOption(
      key: 'guide_timer',
      label: 'Timer',
      icon: Icons.timer_outlined,
    ),
  ];

  static const reminderOptions = <IconOption>[
    IconOption(
      key: 'reminder_medicine',
      label: 'Obat',
      icon: Icons.medication_liquid_outlined,
    ),
    IconOption(
      key: 'reminder_doctor',
      label: 'Dokter',
      icon: Icons.calendar_month_outlined,
    ),
    IconOption(
      key: 'reminder_info',
      label: 'Info',
      icon: Icons.water_drop_outlined,
    ),
    IconOption(
      key: 'reminder_temperature',
      label: 'Suhu',
      icon: Icons.thermostat_auto_outlined,
    ),
    IconOption(
      key: 'reminder_alert',
      label: 'Alarm',
      icon: Icons.notifications_active_outlined,
    ),
  ];

  static const diseaseOptions = <IconOption>[
    IconOption(
      key: 'disease_febrile',
      label: 'Kejang Demam',
      icon: Icons.health_and_safety_outlined,
    ),
    IconOption(
      key: 'disease_fever',
      label: 'Demam Tinggi',
      icon: Icons.thermostat_rounded,
    ),
  ];

  static String defaultDiseaseIconKeyForName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('kejang')) {
      return 'disease_febrile';
    }
    return 'disease_fever';
  }

  static IconData iconFor(String key) {
    return switch (key) {
      'guide_calm' => Icons.self_improvement_rounded,
      'guide_position' => Icons.screen_rotation_alt_rounded,
      'guide_clothes' => Icons.checkroom_rounded,
      'guide_warning' => Icons.do_not_disturb_alt_rounded,
      'guide_timer' => Icons.timer_outlined,
      'reminder_medicine' => Icons.medication_liquid_outlined,
      'reminder_doctor' => Icons.calendar_month_outlined,
      'reminder_info' => Icons.water_drop_outlined,
      'reminder_temperature' => Icons.thermostat_auto_outlined,
      'reminder_alert' => Icons.notifications_active_outlined,
      'disease_febrile' => Icons.health_and_safety_outlined,
      'disease_fever' => Icons.thermostat_rounded,
      _ => Icons.info_outline_rounded,
    };
  }
}
