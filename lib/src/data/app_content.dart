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

class EducationTopic {
  const EducationTopic({
    required this.id,
    required this.tabLabel,
    required this.title,
    required this.description,
    required this.highlightTitle,
    required this.bullets,
  });

  final String id;
  final String tabLabel;
  final String title;
  final String description;
  final String highlightTitle;
  final List<String> bullets;

  EducationTopic copyWith({
    String? id,
    String? tabLabel,
    String? title,
    String? description,
    String? highlightTitle,
    List<String>? bullets,
  }) {
    return EducationTopic(
      id: id ?? this.id,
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
    required this.number,
    required this.title,
    required this.description,
    required this.iconKey,
  });

  final String id;
  final int number;
  final String title;
  final String description;
  final String iconKey;

  IconData get icon => AppIconCatalog.iconFor(iconKey);

  GuideStep copyWith({
    String? id,
    int? number,
    String? title,
    String? description,
    String? iconKey,
  }) {
    return GuideStep(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'title': title,
      'description': description,
      'iconKey': iconKey,
    };
  }

  factory GuideStep.fromJson(Map<String, dynamic> json) {
    return GuideStep(
      id: json['id'] as String? ?? '',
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
    required this.title,
    required this.description,
    required this.timeLabel,
    required this.typeKey,
  });

  final String id;
  final String title;
  final String description;
  final String timeLabel;
  final String typeKey;

  IconData get icon => switch (typeKey) {
    ReminderTypeCatalog.medicine => Icons.medication_liquid_outlined,
    ReminderTypeCatalog.checkup => Icons.calendar_month_outlined,
    _ => Icons.tips_and_updates_outlined,
  };

  String get chipLabel => switch (typeKey) {
    ReminderTypeCatalog.medicine => 'Obat',
    ReminderTypeCatalog.checkup => 'Kontrol',
    _ => 'Tips',
  };

  ReminderItem copyWith({
    String? id,
    String? title,
    String? description,
    String? timeLabel,
    String? typeKey,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      timeLabel: timeLabel ?? this.timeLabel,
      typeKey: typeKey ?? this.typeKey,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'timeLabel': timeLabel,
      'typeKey': typeKey,
    };
  }

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    final legacyStatus = json['statusLabel'] as String? ?? '';
    final legacyIcon = json['iconKey'] as String? ?? '';
    return ReminderItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      timeLabel: json['timeLabel'] as String? ?? '',
      typeKey:
          json['typeKey'] as String? ??
          ReminderTypeCatalog.infer(
            statusLabel: legacyStatus,
            iconKey: legacyIcon,
          ),
    );
  }
}

class ReminderTypeCatalog {
  const ReminderTypeCatalog._();

  static const medicine = 'medicine';
  static const checkup = 'checkup';
  static const tip = 'tip';

  static const values = <String>[medicine, checkup, tip];

  static String infer({
    required String statusLabel,
    required String iconKey,
  }) {
    if (iconKey == 'reminder_medicine') {
      return medicine;
    }
    if (iconKey == 'reminder_doctor') {
      return checkup;
    }
    if (statusLabel == 'Sudah' || statusLabel == 'Belum') {
      return statusLabel == 'Sudah' ? medicine : checkup;
    }
    return tip;
  }
}

class AppContentDefaults {
  const AppContentDefaults._();

  static const educationTopics = <EducationTopic>[
    EducationTopic(
      id: 'topic-definition',
      tabLabel: 'Pengertian',
      title: 'Apa itu Kejang Demam?',
      description:
          'Kejang demam adalah kejang yang terjadi saat suhu tubuh anak meningkat akibat demam, dan paling sering terjadi pada usia 6 bulan sampai 5 tahun.',
      highlightTitle: 'Hal yang Perlu Diketahui',
      bullets: [
        'Umumnya berlangsung singkat dan berhenti sendiri.',
        'Sering terjadi pada anak yang sebelumnya tampak sehat.',
        'Tetap perlu dipantau agar penanganan awal dilakukan dengan tepat.',
      ],
    ),
    EducationTopic(
      id: 'topic-causes',
      tabLabel: 'Penyebab',
      title: 'Apa yang memicu kejang demam?',
      description:
          'Kejang demam biasanya dipicu oleh kenaikan suhu tubuh yang cepat, terutama saat anak sedang mengalami infeksi seperti flu, radang tenggorokan, atau infeksi telinga.',
      highlightTitle: 'Pemicu yang Sering Ditemui',
      bullets: [
        'Demam tinggi yang muncul mendadak.',
        'Infeksi virus atau bakteri pada anak.',
        'Riwayat kejang demam pada keluarga dapat meningkatkan risiko.',
      ],
    ),
    EducationTopic(
      id: 'topic-symptoms',
      tabLabel: 'Tanda Gejala',
      title: 'Tanda yang perlu dikenali orang tua',
      description:
          'Anak bisa tampak kaku, mata mendelik, tubuh tersentak, dan tidak responsif beberapa saat ketika kejang berlangsung.',
      highlightTitle: 'Gejala yang Sering Muncul',
      bullets: [
        'Tubuh kaku atau bergerak tersentak berulang.',
        'Tatapan kosong atau mata mendelik ke atas.',
        'Setelah kejang, anak bisa tampak lemas atau mengantuk.',
      ],
    ),
  ];

  static const guideSteps = <GuideStep>[
    GuideStep(
      id: 'guide-1',
      number: 1,
      title: 'Tetap tenang dan pastikan anak aman',
      description:
          'Pindahkan benda keras atau tajam di sekitar anak agar tidak melukai tubuhnya saat kejang berlangsung.',
      iconKey: 'guide_calm',
    ),
    GuideStep(
      id: 'guide-2',
      number: 2,
      title: 'Posisikan anak miring ke samping',
      description:
          'Posisi miring membantu jalan napas tetap terbuka dan mengurangi risiko tersedak saat ada air liur atau muntah.',
      iconKey: 'guide_position',
    ),
    GuideStep(
      id: 'guide-3',
      number: 3,
      title: 'Longgarkan pakaian yang ketat',
      description:
          'Terutama di sekitar leher agar anak lebih nyaman dan pernapasan tidak terganggu.',
      iconKey: 'guide_clothes',
    ),
    GuideStep(
      id: 'guide-4',
      number: 4,
      title: 'Jangan masukkan apa pun ke mulut anak',
      description:
          'Hindari sendok, jari, kain, atau obat oral saat kejang masih berlangsung.',
      iconKey: 'guide_warning',
    ),
    GuideStep(
      id: 'guide-5',
      number: 5,
      title: 'Catat durasi dan kondisi anak',
      description:
          'Simpan waktu kejadian, durasi, suhu tubuh, dan tindakan yang dilakukan setelah kejang selesai.',
      iconKey: 'guide_timer',
    ),
  ];

  static const reminders = <ReminderItem>[
    ReminderItem(
      id: 'reminder-medicine',
      title: 'Obat Penurun Panas',
      description: 'Paracetamol sesuai arahan dokter.',
      timeLabel: 'Jam 10:00',
      typeKey: ReminderTypeCatalog.medicine,
    ),
    ReminderItem(
      id: 'reminder-doctor',
      title: 'Kontrol ke Dokter',
      description: 'Jadwal kontrol rutin untuk evaluasi kejang demam anak.',
      timeLabel: '15 Mei 2026',
      typeKey: ReminderTypeCatalog.checkup,
    ),
    ReminderItem(
      id: 'reminder-tip',
      title: 'Tips Harian',
      description: 'Simpan catatan suhu tubuh dan durasi kejadian bila kejang muncul kembali.',
      timeLabel: 'Baca sekarang',
      typeKey: ReminderTypeCatalog.tip,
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
      label: 'Tips',
      icon: Icons.tips_and_updates_outlined,
    ),
    IconOption(
      key: 'reminder_alert',
      label: 'Alarm',
      icon: Icons.notifications_active_outlined,
    ),
  ];

  static IconData iconFor(String key) {
    return switch (key) {
      'guide_calm' => Icons.self_improvement_rounded,
      'guide_position' => Icons.screen_rotation_alt_rounded,
      'guide_clothes' => Icons.checkroom_rounded,
      'guide_warning' => Icons.do_not_disturb_alt_rounded,
      'guide_timer' => Icons.timer_outlined,
      'reminder_medicine' => Icons.medication_liquid_outlined,
      'reminder_doctor' => Icons.calendar_month_outlined,
      'reminder_info' => Icons.tips_and_updates_outlined,
      'reminder_alert' => Icons.notifications_active_outlined,
      _ => Icons.info_outline_rounded,
    };
  }
}
