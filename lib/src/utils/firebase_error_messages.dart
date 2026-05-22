import 'package:cloud_firestore/cloud_firestore.dart';

String firebaseActionErrorMessage(
  FirebaseException error, {
  required String actionLabel,
}) {
  switch (error.code) {
    case 'permission-denied':
      return 'Akun ini belum bisa $actionLabel.';
    case 'unauthenticated':
      return 'Sesi Anda sudah berakhir. Silakan masuk lagi.';
    case 'unauthorized':
      return 'Akun ini belum diizinkan mengunggah file ke penyimpanan.';
    case 'unavailable':
      return 'Layanan sedang sibuk. Coba lagi beberapa saat.';
    case 'failed-precondition':
      return 'Layanan penyimpanan belum siap. Coba lagi nanti.';
    case 'deadline-exceeded':
      return 'Permintaan terlalu lama diproses. Coba lagi.';
    case 'quota-exceeded':
      return 'Kuota penyimpanan sedang penuh. Coba file yang lebih kecil atau cek storage Firebase.';
    case 'bucket-not-found':
      return 'Bucket penyimpanan Firebase belum ditemukan. Periksa konfigurasi storage project.';
    case 'project-not-found':
      return 'Project Firebase untuk penyimpanan tidak ditemukan.';
    case 'object-not-found':
      return 'File yang diminta tidak ditemukan di penyimpanan.';
    case 'retry-limit-exceeded':
      return 'Unggah file gagal setelah beberapa percobaan. Cek koneksi lalu coba lagi.';
    case 'invalid-checksum':
      return 'Integritas file gagal diverifikasi saat diunggah. Coba pilih ulang file.';
    case 'canceled':
    case 'cancelled':
      return 'Proses unggah dibatalkan.';
    default:
      return 'Perubahan belum bisa disimpan. Coba lagi.';
  }
}
