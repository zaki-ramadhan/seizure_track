class CloudinaryUploadConfig {
  const CloudinaryUploadConfig({
    required this.cloudName,
    required this.imageUploadPreset,
    required this.videoUploadPreset,
    required this.imageFolder,
    required this.videoFolder,
    required this.educationImageFolder,
    required this.educationVideoFolder,
  });

  final String cloudName;
  final String imageUploadPreset;
  final String videoUploadPreset;
  final String imageFolder;
  final String videoFolder;
  final String educationImageFolder;
  final String educationVideoFolder;

  bool get isReady =>
      cloudName.isNotEmpty &&
      imageUploadPreset.isNotEmpty &&
      videoUploadPreset.isNotEmpty;

  static const current = CloudinaryUploadConfig(
    cloudName: String.fromEnvironment(
      'CLOUDINARY_CLOUD_NAME',
      defaultValue: 'drout9onu',
    ),
    imageUploadPreset: String.fromEnvironment(
      'CLOUDINARY_IMAGE_UPLOAD_PRESET',
      defaultValue: 'seizure_track_guide_images',
    ),
    videoUploadPreset: String.fromEnvironment(
      'CLOUDINARY_VIDEO_UPLOAD_PRESET',
      defaultValue: 'seizure_track_guide_videos',
    ),
    imageFolder: String.fromEnvironment(
      'CLOUDINARY_IMAGE_FOLDER',
      defaultValue: 'seizure-track/guide-images',
    ),
    videoFolder: String.fromEnvironment(
      'CLOUDINARY_VIDEO_FOLDER',
      defaultValue: 'seizure-track/guide-videos',
    ),
    educationImageFolder: String.fromEnvironment(
      'CLOUDINARY_EDUCATION_IMAGE_FOLDER',
      defaultValue: 'seizure_track_education_images',
    ),
    educationVideoFolder: String.fromEnvironment(
      'CLOUDINARY_EDUCATION_VIDEO_FOLDER',
      defaultValue: 'seizure_track_education_videos',
    ),
  );
}
