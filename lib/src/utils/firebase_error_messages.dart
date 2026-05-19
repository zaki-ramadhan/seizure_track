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
    case 'unavailable':
      return 'Layanan sedang sibuk. Coba lagi beberapa saat.';
    case 'failed-precondition':
      return 'Layanan penyimpanan belum siap. Coba lagi nanti.';
    case 'deadline-exceeded':
      return 'Permintaan terlalu lama diproses. Coba lagi.';
    default:
      return 'Perubahan belum bisa disimpan. Coba lagi.';
  }
}
