# Seizure-Track

Seizure-Track adalah aplikasi mobile Flutter untuk kebutuhan klien mahasiswa kesehatan. Aplikasi ini dirancang sebagai media edukasi dan pencatatan kesehatan sederhana untuk membantu orang tua memantau kejadian kejang demam pada anak.

Target utama aplikasi ini saat ini adalah pengguna Android dengan tampilan portrait-only.

## Tujuan Aplikasi

- Menyediakan edukasi singkat tentang kejang demam.
- Menyediakan panduan langkah pertama saat anak mengalami kejang demam.
- Memudahkan pencatatan kejadian secara terstruktur.
- Menyediakan pengingat sederhana dan halaman akun pengguna.

## Fitur Utama

- `Welcome / Auth`
  - Halaman awal
  - Login manual
  - Register manual
- `Beranda`
  - Ringkasan singkat pengguna
  - Akses ke fitur utama
- `Edukasi`
  - Materi pengertian, penyebab, dan tanda gejala
- `Panduan Langkah`
  - Panduan penanganan pertama kejang demam
- `Catatan Kejadian`
  - Input tanggal kejadian
  - Input jam kejadian
  - Dropdown durasi kejang
  - Input suhu tubuh anak
  - Checklist tindakan
  - Input tindakan manual jika memilih `Lainnya`
  - Catatan tambahan
- `Notifikasi`
  - Tampilan reminder/pengingat
  - Halaman riwayat notifikasi
- `Akun Pengguna`
  - Menampilkan data pengguna
  - Ubah profil
  - Ubah password
  - Logout

## Spesifikasi Implementasi Saat Ini

- Frontend: `Flutter`
- Bahasa UI utama: `Indonesia`
- Font: `Inter`
- State sederhana: `InheritedNotifier` + controller lokal
- Penyimpanan lokal: `SharedPreferences`
- Date picker: `calendar_date_picker2`
- Time picker: `day_night_time_picker`
- Dropdown custom: `dropdown_button2`
- Orientasi aplikasi: `portrait only`
- Navigasi:
  - halaman inti tanpa transisi penuh shell
  - halaman detail menggunakan transisi slide

## Offline dan Caching

Saat ini aplikasi sudah memiliki dukungan lokal dasar:

- session login lokal
- penyimpanan data pengguna lokal
- penyimpanan catatan kejadian secara offline

Catatan:

- Sistem ini masih berbasis local storage, belum backend production.
- Belum ada sinkronisasi cloud.
- Belum ada conflict handling multi-device.

## Validasi Form

Form utama sudah memiliki validasi dasar:

- field wajib
- format email
- minimal password
- suhu tubuh numerik dan rentang nilai
- minimal satu tindakan dipilih pada catatan kejadian

Tombol submit pada form utama juga sudah memiliki state loading:

- tombol disable sementara
- teks loading
- spinner kecil saat proses berjalan

## Struktur Halaman Utama

- `/`
  - Welcome
- `/login`
  - Login
- `/register`
  - Register
- `/dashboard`
  - Beranda
- `/education`
  - Edukasi
- `/guide`
  - Panduan langkah
- `/incident`
  - Catatan kejadian
- `/notifications`
  - Notifikasi
- `/notifications/history`
  - Riwayat notifikasi
- `/account`
  - Akun pengguna

## Status Scope

Scope repo ini saat ini masih berfokus pada sisi aplikasi klien/user.

Yang sudah ada:

- UI utama aplikasi
- auth manual lokal
- penyimpanan lokal/offline dasar
- validasi form
- loading state tombol submit

Yang belum final / belum production-ready:

- backend Firebase
- login Google
- push notification sungguhan
- local notification terjadwal
- panel admin
- CRUD admin terhubung backend
- sinkronisasi data online

## Menjalankan Project

Prasyarat:

- Flutter SDK
- Android SDK
- device Android atau emulator

Perintah dasar:

```bash
flutter pub get
flutter run
```

Untuk pengecekan:

```bash
dart analyze
flutter test
```

## Catatan Repo

- `pubspec.lock` sengaja disimpan untuk menjaga dependency aplikasi tetap stabil.
- File cache, build artifact, local config, dan file sensitif sudah diatur melalui `.gitignore`.
- File signing, file Firebase, dan secret environment tidak boleh di-commit ke repo publik.

## Ringkasan

Seizure-Track pada repo ini adalah prototype/aplikasi klien Android untuk edukasi dan pencatatan kejang demam anak, dengan fokus pada UI, flow pengguna, validasi form, dan penyimpanan lokal dasar. Untuk tahap production penuh, aplikasi ini masih memerlukan backend, notifikasi sungguhan, dan integrasi layanan cloud.
