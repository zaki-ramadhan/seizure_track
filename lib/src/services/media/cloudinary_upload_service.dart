import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/cloudinary_upload_config.dart';

enum CloudinaryUploadType { image, video }

class CloudinaryUploadException implements Exception {
  const CloudinaryUploadException(this.message);

  final String message;
}

class CloudinaryUploadResult {
  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
  });

  final String secureUrl;
  final String publicId;
}

class CloudinaryUploadService {
  CloudinaryUploadService({
    CloudinaryUploadConfig config = CloudinaryUploadConfig.current,
    http.Client? client,
  }) : _config = config,
       _client = client ?? http.Client();

  final CloudinaryUploadConfig _config;
  final http.Client _client;
  static const _timeout = Duration(seconds: 40);

  bool get isReady => _config.isReady;

  String get missingConfigMessage =>
      'Unggah media belum siap di aplikasi ini. Hubungi pengelola untuk melengkapi konfigurasi media.';

  Future<CloudinaryUploadResult> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required CloudinaryUploadType type,
    String? publicId,
  }) async {
    _ensureReady();
    final request = http.MultipartRequest('POST', _uploadUri(type))
      ..fields['upload_preset'] = _uploadPreset(type)
      ..fields['folder'] = _folder(type);

    final normalizedPublicId = publicId?.trim() ?? '';
    if (normalizedPublicId.isNotEmpty) {
      request.fields['public_id'] = normalizedPublicId;
    }

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    return _send(request);
  }

  Future<CloudinaryUploadResult> uploadFile({
    required String filePath,
    required CloudinaryUploadType type,
    String? fileName,
    String? publicId,
  }) async {
    _ensureReady();
    final request = http.MultipartRequest('POST', _uploadUri(type))
      ..fields['upload_preset'] = _uploadPreset(type)
      ..fields['folder'] = _folder(type);

    final normalizedPublicId = publicId?.trim() ?? '';
    if (normalizedPublicId.isNotEmpty) {
      request.fields['public_id'] = normalizedPublicId;
    }

    request.files.add(
      await http.MultipartFile.fromPath('file', filePath, filename: fileName),
    );

    return _send(request);
  }

  void _ensureReady() {
    if (!_config.isReady) {
      throw CloudinaryUploadException(missingConfigMessage);
    }
  }

  Uri _uploadUri(CloudinaryUploadType type) {
    final resourceSegment = type == CloudinaryUploadType.image
        ? 'image'
        : 'video';
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/${_config.cloudName}/$resourceSegment/upload',
    );
  }

  String _uploadPreset(CloudinaryUploadType type) {
    return type == CloudinaryUploadType.image
        ? _config.imageUploadPreset
        : _config.videoUploadPreset;
  }

  String _folder(CloudinaryUploadType type) {
    return type == CloudinaryUploadType.image
        ? _config.imageFolder
        : _config.videoFolder;
  }

  Future<CloudinaryUploadResult> _send(http.MultipartRequest request) async {
    try {
      final response = await _client.send(request).timeout(_timeout);
      final body = await response.stream.bytesToString();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CloudinaryUploadException(_messageFromFailureBody(body));
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const CloudinaryUploadException(
          'Unggah media belum bisa diproses saat ini. Coba lagi.',
        );
      }

      final secureUrl = (decoded['secure_url'] as String? ?? '').trim();
      final publicId = (decoded['public_id'] as String? ?? '').trim();
      if (secureUrl.isEmpty || publicId.isEmpty) {
        throw const CloudinaryUploadException(
          'Unggah media berhasil, tetapi hasilnya belum bisa dipakai. Coba lagi.',
        );
      }

      return CloudinaryUploadResult(secureUrl: secureUrl, publicId: publicId);
    } on CloudinaryUploadException {
      rethrow;
    } on TimeoutException {
      throw const CloudinaryUploadException(
        'Unggah media memakan waktu terlalu lama. Periksa koneksi lalu coba lagi.',
      );
    } on SocketException {
      throw const CloudinaryUploadException(
        'Tidak dapat terhubung ke layanan media. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const CloudinaryUploadException(
        'Unggah media belum bisa diproses saat ini. Coba lagi.',
      );
    } on FormatException {
      throw const CloudinaryUploadException(
        'Respons layanan media tidak valid. Coba lagi beberapa saat.',
      );
    } catch (_) {
      throw const CloudinaryUploadException(
        'Unggah media belum bisa diproses saat ini. Coba lagi.',
      );
    }
  }

  String _messageFromFailureBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          final rawMessage = (error['message'] as String? ?? '').toLowerCase();
          if (rawMessage.contains('preset')) {
            return 'Konfigurasi unggah media belum siap. Hubungi pengelola aplikasi.';
          }
          if (rawMessage.contains('file size')) {
            return 'Ukuran file melebihi batas unggah yang diizinkan.';
          }
          if (rawMessage.contains('resource type')) {
            return 'Jenis file tidak sesuai dengan media yang dipilih.';
          }
          if (rawMessage.contains('format')) {
            return 'Format file belum didukung untuk unggah media.';
          }
        }
      }
    } catch (_) {
      // Fall through to generic message.
    }
    return 'Unggah media gagal. Coba file lain atau ulangi beberapa saat lagi.';
  }
}
