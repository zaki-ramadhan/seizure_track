import 'dart:convert';
import 'dart:typed_data';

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
    this.mediaAssets = const [],
  });

  final String id;
  final String tabLabel;
  final String title;
  final String description;
  final String highlightTitle;
  final List<String> bullets;
  final List<GuideMediaAsset> mediaAssets;

  List<GuideMediaAsset> get displayMediaAssets => mediaAssets;

  List<GuideMediaAsset> get imageAssets => displayMediaAssets
      .where((item) => item.isImage && item.hasImageSource)
      .toList(growable: false);

  List<GuideMediaAsset> get videoAssets => displayMediaAssets
      .where((item) => item.isVideo && item.hasVideoSource)
      .toList(growable: false);

  bool get hasImage => imageAssets.isNotEmpty;
  bool get hasVideo => videoAssets.isNotEmpty;

  EducationTopic copyWith({
    String? id,
    String? tabLabel,
    String? title,
    String? description,
    String? highlightTitle,
    List<String>? bullets,
    List<GuideMediaAsset>? mediaAssets,
  }) {
    return EducationTopic(
      id: id ?? this.id,
      tabLabel: tabLabel ?? this.tabLabel,
      title: title ?? this.title,
      description: description ?? this.description,
      highlightTitle: highlightTitle ?? this.highlightTitle,
      bullets: bullets ?? this.bullets,
      mediaAssets: mediaAssets ?? this.mediaAssets,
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
      'mediaAssets': mediaAssets.map((item) => item.toJson()).toList(),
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
      mediaAssets: (json['mediaAssets'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (item) => GuideMediaAsset.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList(growable: false),
    );
  }
}

class GuideStep {
  const GuideStep({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    this.imageData,
    this.mediaAssets = const [],
  });

  final String id;
  final int number;
  final String title;
  final String description;
  final String? imageData;
  final List<GuideMediaAsset> mediaAssets;

  List<GuideMediaAsset> get displayMediaAssets {
    if (mediaAssets.isNotEmpty) {
      return mediaAssets;
    }
    final legacyImageData = imageData?.trim() ?? '';
    if (legacyImageData.isEmpty) {
      return const [];
    }
    return [
      GuideMediaAsset(
        id: '$id-legacy-image',
        typeKey: GuideMediaAssetTypeCatalog.image,
        imageData: legacyImageData,
      ),
    ];
  }

  List<GuideMediaAsset> get imageAssets => displayMediaAssets
      .where((item) => item.isImage && item.hasImageSource)
      .toList(growable: false);

  List<GuideMediaAsset> get videoAssets => displayMediaAssets
      .where((item) => item.isVideo && item.hasVideoSource)
      .toList(growable: false);

  bool get hasImage => imageAssets.isNotEmpty;
  bool get hasVideo => videoAssets.isNotEmpty;

  Uint8List? get imageBytes {
    final coverImage = imageAssets.isEmpty ? null : imageAssets.first;
    return coverImage?.imageBytes;
  }

  GuideStep copyWith({
    String? id,
    int? number,
    String? title,
    String? description,
    String? imageData,
    List<GuideMediaAsset>? mediaAssets,
  }) {
    return GuideStep(
      id: id ?? this.id,
      number: number ?? this.number,
      title: title ?? this.title,
      description: description ?? this.description,
      imageData: imageData ?? this.imageData,
      mediaAssets: mediaAssets ?? this.mediaAssets,
    );
  }

  Map<String, dynamic> toJson() {
    final firstImageData = imageAssets.isEmpty
        ? imageData
        : imageAssets.first.imageData;
    return <String, dynamic>{
      'id': id,
      'number': number,
      'title': title,
      'description': description,
      'imageData': (firstImageData == null || firstImageData.trim().isEmpty)
          ? null
          : firstImageData,
      'mediaAssets': displayMediaAssets.map((item) => item.toJson()).toList(),
    };
  }

  factory GuideStep.fromJson(Map<String, dynamic> json) {
    return GuideStep(
      id: json['id'] as String? ?? '',
      number: json['number'] as int? ?? 1,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      imageData: json['imageData'] as String?,
      mediaAssets: (json['mediaAssets'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (item) => GuideMediaAsset.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList(growable: false),
    );
  }
}

class GuideMediaAssetTypeCatalog {
  const GuideMediaAssetTypeCatalog._();

  static const image = 'image';
  static const video = 'video';

  static const values = <String>[image, video];
}

class GuideMediaAsset {
  const GuideMediaAsset({
    required this.id,
    required this.typeKey,
    this.imageData = '',
    this.imageUrl = '',
    this.imageStoragePath = '',
    this.videoUrl = '',
    this.videoStoragePath = '',
    this.videoLabel = '',
    this.previewImageData = '',
  });

  final String id;
  final String typeKey;
  final String imageData;
  final String imageUrl;
  final String imageStoragePath;
  final String videoUrl;
  final String videoStoragePath;
  final String videoLabel;
  final String previewImageData;

  bool get isImage => typeKey == GuideMediaAssetTypeCatalog.image;
  bool get isVideo => typeKey == GuideMediaAssetTypeCatalog.video;
  bool get hasImageSource => imageBytes != null || imageUrl.trim().isNotEmpty;
  bool get hasVideoSource => videoUrl.trim().isNotEmpty;
  String get imageSource => imageUrl.trim();
  String get videoSource => videoUrl.trim();
  String get storagePath =>
      isImage ? imageStoragePath.trim() : videoStoragePath.trim();

  Uint8List? get imageBytes {
    final raw = imageData.trim();
    if (raw.isEmpty) {
      return null;
    }
    final base64Segment = raw.startsWith('data:') ? raw.split(',').last : raw;
    try {
      return base64Decode(base64Segment);
    } on FormatException {
      return null;
    }
  }

  Uint8List? get previewImageBytes {
    final raw = previewImageData.trim();
    if (raw.isEmpty) {
      return imageBytes;
    }
    final base64Segment = raw.startsWith('data:') ? raw.split(',').last : raw;
    try {
      return base64Decode(base64Segment);
    } on FormatException {
      return imageBytes;
    }
  }

  GuideMediaAsset copyWith({
    String? id,
    String? typeKey,
    String? imageData,
    String? imageUrl,
    String? imageStoragePath,
    String? videoUrl,
    String? videoStoragePath,
    String? videoLabel,
    String? previewImageData,
  }) {
    return GuideMediaAsset(
      id: id ?? this.id,
      typeKey: typeKey ?? this.typeKey,
      imageData: imageData ?? this.imageData,
      imageUrl: imageUrl ?? this.imageUrl,
      imageStoragePath: imageStoragePath ?? this.imageStoragePath,
      videoUrl: videoUrl ?? this.videoUrl,
      videoStoragePath: videoStoragePath ?? this.videoStoragePath,
      videoLabel: videoLabel ?? this.videoLabel,
      previewImageData: previewImageData ?? this.previewImageData,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'typeKey': typeKey,
      'imageData': imageData.trim().isEmpty ? null : imageData,
      'imageUrl': imageUrl.trim().isEmpty ? null : imageUrl.trim(),
      'imageStoragePath': imageStoragePath.trim().isEmpty
          ? null
          : imageStoragePath.trim(),
      'videoUrl': videoUrl.trim().isEmpty ? null : videoUrl.trim(),
      'videoStoragePath': videoStoragePath.trim().isEmpty
          ? null
          : videoStoragePath.trim(),
      'videoLabel': videoLabel.trim().isEmpty ? null : videoLabel.trim(),
      'previewImageData': previewImageData.trim().isEmpty
          ? null
          : previewImageData.trim(),
    };
  }

  factory GuideMediaAsset.fromJson(Map<String, dynamic> json) {
    final typeKey =
        json['typeKey'] as String? ?? GuideMediaAssetTypeCatalog.image;
    return GuideMediaAsset(
      id: json['id'] as String? ?? '',
      typeKey: GuideMediaAssetTypeCatalog.values.contains(typeKey)
          ? typeKey
          : GuideMediaAssetTypeCatalog.image,
      imageData: json['imageData'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      imageStoragePath: json['imageStoragePath'] as String? ?? '',
      videoUrl: json['videoUrl'] as String? ?? '',
      videoStoragePath: json['videoStoragePath'] as String? ?? '',
      videoLabel: json['videoLabel'] as String? ?? '',
      previewImageData: json['previewImageData'] as String? ?? '',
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
    this.createdAtIso = '',
  });

  final String id;
  final String title;
  final String description;
  final String timeLabel;
  final String typeKey;
  final String createdAtIso;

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

  bool get showsDetailLabel =>
      typeKey != ReminderTypeCatalog.tip && timeLabel.trim().isNotEmpty;

  ReminderItem copyWith({
    String? id,
    String? title,
    String? description,
    String? timeLabel,
    String? typeKey,
    String? createdAtIso,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      timeLabel: timeLabel ?? this.timeLabel,
      typeKey: typeKey ?? this.typeKey,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'timeLabel': timeLabel,
      'typeKey': typeKey,
      'createdAtIso': createdAtIso,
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
      createdAtIso: json['createdAtIso'] as String? ?? '',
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

  static String infer({required String statusLabel, required String iconKey}) {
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
      mediaAssets: [
        GuideMediaAsset(
          id: 'asset-def-video',
          typeKey: GuideMediaAssetTypeCatalog.video,
          videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
          videoLabel: 'Video Pengertian Kejang Demam',
        ),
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
      mediaAssets: [
        GuideMediaAsset(
          id: 'asset-causes-video',
          typeKey: GuideMediaAssetTypeCatalog.video,
          videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
          videoLabel: 'Video Penyebab Kejang Demam',
        ),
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
      mediaAssets: [
        GuideMediaAsset(
          id: 'asset-symptoms-video',
          typeKey: GuideMediaAssetTypeCatalog.video,
          videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
          videoLabel: 'Video Tanda Gejala Kejang',
        ),
      ],
    ),
  ];

  static const guideSteps = <GuideStep>[
    GuideStep(
      id: 'guide-1',
      number: 1,
      title: 'Baringkan anak pada tempat aman',
      description:
          'Pindahkan benda keras atau tajam di sekitar anak agar tidak melukai tubuhnya saat kejang berlangsung.',
    ),
    GuideStep(
      id: 'guide-2',
      number: 2,
      title: 'Miringkan kepala ke salah satu sisi',
      description:
          'Posisi miring membantu jalan napas tetap terbuka dan mengurangi risiko tersedak saat ada air liur atau muntah.',
    ),
    GuideStep(
      id: 'guide-3',
      number: 3,
      title: 'Longgarkan pakaian yang ketat',
      description:
          'Terutama di sekitar leher agar anak lebih nyaman dan pernapasan tidak terganggu.',
    ),
    GuideStep(
      id: 'guide-4',
      number: 4,
      title: 'Jangan masukkan benda apa pun ke dalam mulut anak',
      description:
          'Hindari sendok, jari, kain, empeng, atau obat oral saat kejang masih berlangsung karena berisiko menyumbat jalan napas.',
    ),
    GuideStep(
      id: 'guide-5',
      number: 5,
      title: 'Jangan menahan gerakan kejang',
      description:
          'Hindari memegangi atau menahan tubuh anak secara paksa saat kejang, biarkan kejang selesai dengan sendirinya sambil terus diawasi.',
    ),
    GuideStep(
      id: 'guide-6',
      number: 6,
      title: 'Catat waktu mulai kejang',
      description:
          'Perhatikan jam dan catat durasi kejang, suhu tubuh, serta gejala lain untuk dilaporkan ke dokter jika perlu.',
    ),
    GuideStep(
      id: 'guide-7',
      number: 7,
      title: 'Hubungi tenaga kesehatan jika kejang > 5 menit',
      description:
          'Jika kejang berlangsung lebih dari 5 menit, segera bawa anak ke fasilitas pelayanan kesehatan terdekat.',
    ),
  ];

  static const reminders = <ReminderItem>[
    ReminderItem(
      id: 'reminder-tip',
      title: 'Tips Harian',
      description:
          'Simpan catatan suhu tubuh dan durasi kejadian bila kejang muncul kembali.',
      timeLabel: 'Baca sekarang',
      typeKey: ReminderTypeCatalog.tip,
    ),
  ];
}
