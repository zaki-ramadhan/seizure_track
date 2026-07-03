import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/cloudinary_upload_config.dart';

enum CloudinaryUploadType { image, video }

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.publicId,
    required this.secureUrl,
    required this.format,
    required this.bytes,
    required this.width,
    required this.height,
  });

  final String publicId;
  final String secureUrl;
  final String format;
  final int bytes;
  final int width;
  final int height;

  factory CloudinaryUploadResult.fromJson(Map<String, dynamic> json) {
    return CloudinaryUploadResult(
      publicId: json['public_id'] as String? ?? '',
      secureUrl: json['secure_url'] as String? ?? '',
      format: json['format'] as String? ?? '',
      bytes: json['bytes'] as int? ?? 0,
      width: json['width'] as int? ?? 0,
      height: json['height'] as int? ?? 0,
    );
  }
}

class CloudinaryUploadException implements Exception {
  const CloudinaryUploadException(this.message);
  final String message;

  @override
  String toString() => message;
}

class MultipartRequestWithProgress extends http.MultipartRequest {
  MultipartRequestWithProgress(
    super.method,
    super.url, {
    this.onProgress,
  });

  final void Function(int bytesSent, int totalBytes)? onProgress;

  @override
  http.ByteStream finalize() {
    final byteStream = super.finalize();
    if (onProgress == null) return byteStream;

    final total = contentLength;
    int bytesSent = 0;

    final transformer = StreamTransformer<List<int>, List<int>>.fromHandlers(
      handleData: (data, sink) {
        bytesSent += data.length;
        onProgress!(bytesSent, total);
        sink.add(data);
      },
    );

    return http.ByteStream(byteStream.transform(transformer));
  }
}

class CloudinaryUploadService {
  CloudinaryUploadService({CloudinaryUploadConfig? config})
    : _config = config ?? CloudinaryUploadConfig.current;

  final CloudinaryUploadConfig _config;

  bool get isReady => _config.isReady;

  String get missingConfigMessage =>
      'Konfigurasi media aplikasi belum lengkap. Hubungi admin atau developer.';

  void _ensureReady() {
    if (!isReady) {
      throw CloudinaryUploadException(missingConfigMessage);
    }
  }

  Uri _uploadUri(CloudinaryUploadType type) {
    final resourceType = type == CloudinaryUploadType.image ? 'image' : 'video';
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/${_config.cloudName}/$resourceType/upload',
    );
  }

  String _uploadPreset(CloudinaryUploadType type) {
    return type == CloudinaryUploadType.image
        ? _config.imageUploadPreset
        : _config.videoUploadPreset;
  }

  String _folder(CloudinaryUploadType type, {String? folderOverride}) {
    if (folderOverride != null && folderOverride.trim().isNotEmpty) {
      return folderOverride.trim();
    }
    return type == CloudinaryUploadType.image
        ? _config.imageFolder
        : _config.videoFolder;
  }

  Future<CloudinaryUploadResult> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required CloudinaryUploadType type,
    String? publicId,
    String? folder,
    void Function(int sent, int total)? onProgress,
    http.Client? client,
  }) async {
    _ensureReady();
    final request = MultipartRequestWithProgress('POST', _uploadUri(type), onProgress: onProgress)
      ..fields['upload_preset'] = _uploadPreset(type)
      ..fields['folder'] = _folder(type, folderOverride: folder);

    final normalizedPublicId = publicId?.trim() ?? '';
    if (normalizedPublicId.isNotEmpty) {
      request.fields['public_id'] = normalizedPublicId;
    }

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    return _send(request, client: client);
  }

  Future<CloudinaryUploadResult> uploadFile({
    required String filePath,
    required CloudinaryUploadType type,
    String? fileName,
    String? publicId,
    String? folder,
    void Function(int sent, int total)? onProgress,
    http.Client? client,
  }) async {
    _ensureReady();
    final request = MultipartRequestWithProgress('POST', _uploadUri(type), onProgress: onProgress)
      ..fields['upload_preset'] = _uploadPreset(type)
      ..fields['folder'] = _folder(type, folderOverride: folder);

    final normalizedPublicId = publicId?.trim() ?? '';
    if (normalizedPublicId.isNotEmpty) {
      request.fields['public_id'] = normalizedPublicId;
    }

    request.files.add(
      await http.MultipartFile.fromPath('file', filePath, filename: fileName),
    );

    return _send(request, client: client);
  }

  Future<CloudinaryUploadResult> _send(
    http.MultipartRequest request, {
    http.Client? client,
  }) async {
    final activeClient = client ?? http.Client();
    try {
      final response = await activeClient.send(request).timeout(const Duration(minutes: 10));
      final responseData = await response.stream.bytesToString();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final json = jsonDecode(responseData) as Map<String, dynamic>;
        return CloudinaryUploadResult.fromJson(json);
      }

      final errorBody = jsonDecode(responseData) as Map<String, dynamic>;
      final errorMessage =
          (errorBody['error'] as Map?)?['message']?.toString() ??
          'Gagal mengunggah media (${response.statusCode})';
      throw CloudinaryUploadException(errorMessage);
    } on TimeoutException {
      throw const CloudinaryUploadException(
        'Unggah media memakan waktu terlalu lama. Pastikan koneksi stabil.',
      );
    } on SocketException {
      throw const CloudinaryUploadException(
        'Tidak ada koneksi internet untuk mengunggah media.',
      );
    } catch (e) {
      if (e is CloudinaryUploadException) {
        rethrow;
      }
      throw CloudinaryUploadException(_parseGenericError(e));
    } finally {
      if (client == null) {
        activeClient.close();
      }
    }
  }

  String _parseGenericError(Object error) {
    try {
      final message = error.toString().toLowerCase();
      if (message.contains('invalid image file')) {
        return 'Format file foto tidak didukung atau file rusak.';
      }
      if (message.contains('file size too large')) {
        return 'Ukuran file terlalu besar untuk diunggah.';
      }

      // Check for common HTTP exceptions
      if (error is http.ClientException) {
        final inner = error.message.toLowerCase();
        if (inner.contains('not found')) {
          return 'Layanan unggah media tidak ditemukan. Hubungi developer.';
        }
        if (inner.contains('unauthorized')) {
          return 'Akses unggah media ditolak. Periksa konfigurasi aplikasi.';
        }
      }

      // Handle raw Cloudinary response error structure if it leaked into the message
      if (message.contains('"error"') && message.contains('"message"')) {
        final start = message.indexOf('"message":') + 10;
        final end = message.indexOf('"', start + 1);
        if (start > 10 && end > start) {
          final extracted = message.substring(start, end).trim();
          if (extracted.isNotEmpty) {
            if (extracted.contains('format is not supported')) {
              return 'Format file belum didukung untuk unggah media.';
            }
          }
        }
      }
    } catch (_) {
      // Fall through to generic message.
    }
    return 'Unggah media gagal. Coba file lain atau ulangi beberapa saat lagi.';
  }
}
