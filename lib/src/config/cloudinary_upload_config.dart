class CloudinaryUploadConfig {
  const CloudinaryUploadConfig({
    required this.cloudName,
    required this.imageUploadPreset,
    required this.videoUploadPreset,
    required this.imageFolder,
    required this.videoFolder,
  });

  final String cloudName;
  final String imageUploadPreset;
  final String videoUploadPreset;
  final String imageFolder;
  final String videoFolder;

  bool get isReady =>
      cloudName.isNotEmpty &&
      imageUploadPreset.isNotEmpty &&
      videoUploadPreset.isNotEmpty;

  static const current = CloudinaryUploadConfig(
    cloudName: String.fromEnvironment('CLOUDINARY_CLOUD_NAME'),
    imageUploadPreset: String.fromEnvironment('CLOUDINARY_IMAGE_UPLOAD_PRESET'),
    videoUploadPreset: String.fromEnvironment('CLOUDINARY_VIDEO_UPLOAD_PRESET'),
    imageFolder: String.fromEnvironment(
      'CLOUDINARY_IMAGE_FOLDER',
      defaultValue: 'seizure-track/guide-images',
    ),
    videoFolder: String.fromEnvironment(
      'CLOUDINARY_VIDEO_FOLDER',
      defaultValue: 'seizure-track/guide-videos',
    ),
  );
}
