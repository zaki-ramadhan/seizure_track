import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/care_schedule.dart';
import '../services/device_notification_service.dart';
import '../services/firebase/firebase_auth_service.dart';
import '../services/firebase/firestore_user_service.dart';
import '../services/local_cache_service.dart';

enum SessionMode { user, admin }

class AdminOverviewStats {
  const AdminOverviewStats({
    required this.totalUsers,
    required this.totalAdmins,
    required this.totalChildren,
  });

  final int totalUsers;
  final int totalAdmins;
  final int totalChildren;
}

class AppSessionController extends ChangeNotifier {
  AppSessionController(
    this._authService,
    this._userService,
    this._cacheService, {
    DeviceNotificationService? notificationService,
  }) : _notificationService =
           notificationService ?? DeviceNotificationService.instance;

  final FirebaseAuthService _authService;
  final FirestoreUserService _userService;
  final LocalCacheService _cacheService;
  final DeviceNotificationService _notificationService;
  AppUser? _currentUser;
  bool _isInitialized = false;
  SessionMode? _sessionMode;

  AppUser? get currentUser => _currentUser;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _sessionMode == SessionMode.admin;
  bool get isUser => _sessionMode == SessionMode.user;
  SessionMode? get sessionMode => _sessionMode;

  String get parentName => _currentUser?.parentName.trim().isNotEmpty == true
      ? _currentUser!.parentName
      : 'Ayah / Bunda';
  String get email => _currentUser?.email ?? 'orangtua@mail.com';
  String get phone => _currentUser?.phone ?? '08xx-xxxx-xxxx';
  String get address => _currentUser?.address ?? 'Bandung, Jawa Barat';
  List<ChildProfile> get childProfiles =>
      _currentUser?.childProfiles ?? const [];
  List<CareSchedule> get careSchedules =>
      _currentUser?.careSchedules ?? const [];
  ChildProfile? get activeChild => _currentUser?.activeChild;
  String? get activeChildId => activeChild?.id;
  String get childName => activeChild?.name ?? 'Belum ada anak aktif';
  String get childBirthDate => activeChild?.birthDate ?? '';
  String get childGender => activeChild?.gender ?? '';
  String get childAllergyHistory => activeChild?.allergyHistory ?? '';
  List<CareSchedule> get activeChildCareSchedules {
    final childId = activeChildId;
    if (childId == null || childId.isEmpty) {
      return const [];
    }
    final items = careSchedules
        .where((item) => item.childId == childId)
        .toList();
    items.sort(_compareSchedules);
    return items;
  }

  Future<void> load() async {
    try {
      final authUser = _authService.currentUser;
      if (authUser == null) {
        await _cacheService.clearActiveSession();
        _currentUser = null;
        _sessionMode = null;
      } else {
        AppUser? profile;
        try {
          final readyUser = await _authService.ensureFreshSession(authUser);
          profile = await _loadProfileForAuthUser(readyUser);
          await _cacheService.saveUser(profile);
          await _cacheService.saveActiveEmail(profile.email);
          await _cacheService.saveActiveSessionMode(
            profile.isAdmin ? 'admin' : 'user',
          );
        } catch (error) {
          debugPrint('AppSessionController.load network failed, trying offline cache: $error');
          final email = authUser.email ?? '';
          if (email.isNotEmpty) {
            profile = await _cacheService.getUserByEmail(email);
          }
          profile ??= await _cacheService.getStoredUser();
          if (profile == null) {
            rethrow;
          }
        }
        _currentUser = profile;
        _sessionMode = profile.isAdmin
            ? SessionMode.admin
            : SessionMode.user;
        try {
          await _syncCurrentDevicePushToken();
          await _primeDisplayNotificationPermission();
        } catch (_) {}
      }
    } catch (error, stackTrace) {
      debugPrint('AppSessionController.load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      await _cacheService.clearActiveSession();
      _currentUser = null;
      _sessionMode = null;
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<String?> register({
    required String parentName,
    required String email,
    required String password,
    required String childName,
    required String phone,
    required String address,
  }) async {
    try {
      final credential = await _authService.register(
        email: email,
        password: password,
      );
      final authUser = credential.user;
      if (authUser == null) {
        return 'Akun gagal dibuat. Silakan coba lagi.';
      }
      await _authService.updateDisplayName(parentName);
      final readyUser = await _authService.ensureFreshSession(authUser);

      final firstChild = ChildProfile(
        id: _buildChildId(),
        name: childName.trim(),
      );
      final user = await _userService.upsertFromAuthUser(
        readyUser,
        role: AppUserRole.user,
        parentName: parentName,
        phone: phone,
        address: address,
        childProfiles: [firstChild],
        activeChildId: firstChild.id,
      );
      await _cacheService.saveUser(user);
      await _cacheService.saveActiveEmail(user.email);
      await _cacheService.saveActiveSessionMode('user');
      _currentUser = user;
      _sessionMode = SessionMode.user;
      await _syncCurrentDevicePushToken();
      await _primeDisplayNotificationPermission();
      try {
        await _notificationService.syncForUser(user);
      } catch (_) {}
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapAuthError(error, registerFlow: true);
    } on FirebaseException catch (error) {
      return _mapBackendError(error, registerFlow: true);
    } catch (error, stackTrace) {
      debugPrint('AppSessionController.register failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return 'Terjadi kendala saat membuat akun. Silakan coba lagi.';
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _authService.signIn(
        email: email,
        password: password,
      );
      final authUser = credential.user;
      if (authUser == null) {
        return 'Login gagal. Akun tidak ditemukan.';
      }
      final readyUser = await _authService.ensureFreshSession(authUser);
      final profile = await _loadProfileForAuthUser(readyUser);
      await _cacheService.saveUser(profile);
      await _cacheService.saveActiveEmail(profile.email);
      await _cacheService.saveActiveSessionMode(
        profile.isAdmin ? 'admin' : 'user',
      );
      _currentUser = profile;
      _sessionMode = profile.isAdmin ? SessionMode.admin : SessionMode.user;
      await _syncCurrentDevicePushToken();
      await _primeDisplayNotificationPermission();
      try {
        await _notificationService.syncForUser(profile);
      } catch (_) {}
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapLoginAuthError(error);
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (error, stackTrace) {
      debugPrint('AppSessionController.login failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return 'Login gagal. Silakan coba lagi.';
    }
  }

  Future<String?> logout() async {
    try {
      await _removeCurrentDevicePushToken();
      await _authService.signOut();
      await _cacheService.clearActiveSession();
      await _notificationService.cancelAllCareScheduleNotifications();
      _currentUser = null;
      _sessionMode = null;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapLogoutError(error);
    } catch (_) {
      return 'Gagal keluar dari akun. Silakan coba lagi.';
    }
  }

  Future<String?> enforceAdminReauthOnLaunch() async {
    if (!isAdmin) {
      return null;
    }
    return logout();
  }

  Future<({String? error, String? success})> updateProfile({
    required String parentName,
    required String email,
    required String phone,
    required String address,
  }) async {
    final current = _currentUser;
    if (current == null) {
      return (error: 'Sesi pengguna tidak ditemukan.', success: null);
    }

    final normalizedEmail = email.trim().toLowerCase();
    final emailChanged = normalizedEmail != current.email.trim().toLowerCase();

    try {
      if (emailChanged) {
        await _authService.updateEmail(normalizedEmail);
      }
      await _authService.updateDisplayName(parentName);
      final updated = current.copyWith(
        parentName: parentName.trim(),
        email: emailChanged ? current.email : normalizedEmail,
        phone: phone.trim(),
        address: address.trim(),
      );
      try {
        await _userService.updateUser(updated);
      } catch (error) {
        debugPrint('AppSessionController.updateProfile cloud sync failed: $error');
      }
      await _cacheService.saveUser(updated);
      _currentUser = updated;
      _sessionMode = SessionMode.user;
      notifyListeners();
      return (
        error: null,
        success: emailChanged
            ? 'Profil berhasil diperbarui. Cek email baru Anda untuk verifikasi perubahan email, lalu login ulang.'
            : 'Profil berhasil diperbarui.',
      );
    } on FirebaseAuthException catch (error) {
      return (error: _mapProfileError(error), success: null);
    } catch (_) {
      return (
        error: 'Profil gagal diperbarui. Silakan coba lagi.',
        success: null,
      );
    }
  }

  Future<String?> addChild({
    required String name,
    required String birthDate,
    required String gender,
    required String allergyHistory,
  }) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    final child = ChildProfile(
      id: _buildChildId(),
      name: name.trim(),
      birthDate: birthDate.trim(),
      gender: gender.trim(),
      allergyHistory: allergyHistory.trim(),
    );
    final updated = current.copyWith(
      childProfiles: [...current.childProfiles, child],
      activeChildId: child.id,
    );
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Data anak gagal ditambahkan. Silakan coba lagi.';
    }
  }

  Future<String?> updateChild({
    required String childId,
    required String name,
    required String birthDate,
    required String gender,
    required String allergyHistory,
  }) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    final updatedChildren = current.childProfiles
        .map(
          (item) => item.id == childId
              ? item.copyWith(
                  name: name.trim(),
                  birthDate: birthDate.trim(),
                  gender: gender.trim(),
                  allergyHistory: allergyHistory.trim(),
                )
              : item,
        )
        .toList(growable: false);
    final updated = current.copyWith(childProfiles: updatedChildren);
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Data anak gagal diperbarui. Silakan coba lagi.';
    }
  }

  Future<String?> removeChild(String childId) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    if (current.childProfiles.length <= 1) {
      return 'Minimal satu data anak harus tetap tersedia.';
    }
    final updatedChildren = current.childProfiles
        .where((item) => item.id != childId)
        .toList(growable: false);
    final nextActiveId = current.activeChildId == childId
        ? updatedChildren.first.id
        : current.activeChildId;
    final updated = current.copyWith(
      childProfiles: updatedChildren,
      careSchedules: current.careSchedules
          .where((item) => item.childId != childId)
          .toList(growable: false),
      activeChildId: nextActiveId,
    );
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Data anak gagal dihapus. Silakan coba lagi.';
    }
  }

  Future<String?> selectActiveChild(String childId) async {
    final current = _currentUser;
    if (current == null ||
        !current.childProfiles.any((item) => item.id == childId)) {
      return 'Data anak yang dipilih tidak ditemukan.';
    }
    final updated = current.copyWith(activeChildId: childId);
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Anak aktif gagal diubah. Silakan coba lagi.';
    }
  }

  Future<String?> upsertCareSchedule(CareSchedule schedule) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    if (!current.childProfiles.any((item) => item.id == schedule.childId)) {
      return 'Data anak untuk jadwal ini tidak ditemukan.';
    }
    final nextSchedules = current.careSchedules.toList(growable: true);
    final existingIndex = nextSchedules.indexWhere(
      (item) => item.id == schedule.id,
    );
    if (existingIndex >= 0) {
      nextSchedules[existingIndex] = schedule;
    } else {
      nextSchedules.add(schedule);
    }
    final updated = current.copyWith(
      careSchedules: nextSchedules.toList(growable: false),
    );
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Jadwal belum bisa disimpan. Silakan coba lagi.';
    }
  }

  Future<String?> upsertCareSchedules(List<CareSchedule> schedules) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    if (schedules.isEmpty) {
      return null;
    }
    final nextSchedules = current.careSchedules.toList(growable: true);
    for (final schedule in schedules) {
      if (!current.childProfiles.any((item) => item.id == schedule.childId)) {
        return 'Data anak untuk salah satu jadwal tidak ditemukan.';
      }
      final existingIndex = nextSchedules.indexWhere(
        (item) => item.id == schedule.id,
      );
      if (existingIndex >= 0) {
        nextSchedules[existingIndex] = schedule;
      } else {
        nextSchedules.add(schedule);
      }
    }
    final updated = current.copyWith(
      careSchedules: nextSchedules.toList(growable: false),
    );
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Jadwal belum bisa disimpan. Silakan coba lagi.';
    }
  }

  Future<String?> deleteCareSchedule(String scheduleId) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    final updated = current.copyWith(
      careSchedules: current.careSchedules
          .where((item) => item.id != scheduleId)
          .toList(growable: false),
    );
    try {
      await _persistCurrentUser(updated);
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Jadwal belum bisa dihapus. Silakan coba lagi.';
    }
  }

  Future<({String? error, String? success})> updateAdminProfile({
    required String adminName,
    required String email,
  }) async {
    final current = _currentUser;
    if (current == null) {
      return (error: 'Sesi admin tidak ditemukan.', success: null);
    }

    final normalizedEmail = email.trim().toLowerCase();
    final emailChanged = normalizedEmail != current.email.trim().toLowerCase();
    try {
      if (emailChanged) {
        await _authService.updateEmail(normalizedEmail);
      }
      await _authService.updateDisplayName(adminName);
      final updated = current.copyWith(
        parentName: adminName.trim(),
        email: emailChanged ? current.email : normalizedEmail,
        phone: '-',
        address: 'Panel Admin Lokal',
      );
      await _userService.updateUser(updated);
      _currentUser = updated;
      _sessionMode = SessionMode.admin;
      notifyListeners();
      return (
        error: null,
        success: emailChanged
            ? 'Profil admin berhasil diperbarui. Cek email baru admin untuk verifikasi perubahan email, lalu login ulang.'
            : 'Akun admin berhasil diperbarui.',
      );
    } on FirebaseAuthException catch (error) {
      return (error: _mapProfileError(error), success: null);
    } catch (_) {
      return (
        error: 'Akun admin gagal diperbarui. Silakan coba lagi.',
        success: null,
      );
    }
  }

  Future<String?> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    try {
      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } on FirebaseAuthException catch (error) {
      return _mapChangePasswordError(error);
    } catch (_) {
      return 'Password gagal diperbarui. Silakan coba lagi.';
    }
  }

  Future<AdminOverviewStats> loadAdminOverviewStats() async {
    final users = await _userService.getAllUsers();
    var totalUsers = 0;
    var totalAdmins = 0;
    var totalChildren = 0;

    for (final user in users) {
      if (user.isAdmin) {
        totalAdmins += 1;
        continue;
      }
      totalUsers += 1;
      totalChildren += user.childProfiles.length;
    }

    return AdminOverviewStats(
      totalUsers: totalUsers,
      totalAdmins: totalAdmins,
      totalChildren: totalChildren,
    );
  }

  Future<void> _persistCurrentUser(AppUser user) async {
    try {
      await _userService.updateUser(user);
    } catch (error) {
      debugPrint('AppSessionController._persistCurrentUser failed to sync to cloud (offline?): $error');
    }
    await _cacheService.saveUser(user);
    try {
      await _notificationService.syncForUser(user);
    } catch (_) {}
    _currentUser = user;
    _sessionMode = user.isAdmin ? SessionMode.admin : SessionMode.user;
    try {
      await _syncCurrentDevicePushToken();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> handleDevicePushTokenRefresh(String token) async {
    final current = _currentUser;
    if (current == null || current.isAdmin) {
      return;
    }
    await _userService.addDevicePushToken(uid: current.uid, token: token);
    _updateCurrentUserPushTokenState(token: token);
    notifyListeners();
  }

  Future<String?> refreshCurrentDevicePushTokenRegistration() async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }
    if (current.isAdmin) {
      return 'Diagnostik token hanya tersedia untuk akun pengguna.';
    }
    final token = await _notificationService.getDevicePushToken();
    if (token == null || token.trim().isEmpty) {
      return 'Token perangkat belum tersedia. Coba buka ulang aplikasi lalu ulangi.';
    }
    try {
      await _userService.addDevicePushToken(uid: current.uid, token: token);
      _updateCurrentUserPushTokenState(token: token);
      final refreshed = await _userService.getUserById(current.uid);
      if (refreshed != null) {
        _currentUser = refreshed;
      }
      notifyListeners();
      return null;
    } on FirebaseException catch (error) {
      return _mapBackendError(error);
    } catch (_) {
      return 'Sinkron token perangkat gagal. Silakan coba lagi.';
    }
  }

  Future<void> _syncCurrentDevicePushToken() async {
    final current = _currentUser;
    if (current == null || current.isAdmin) {
      return;
    }
    final token = await _notificationService.getDevicePushToken();
    if (token == null || token.trim().isEmpty) {
      return;
    }
    await _userService.addDevicePushToken(uid: current.uid, token: token);
    _updateCurrentUserPushTokenState(token: token);
  }

  Future<void> _removeCurrentDevicePushToken() async {
    final current = _currentUser;
    if (current == null || current.isAdmin) {
      return;
    }
    final token = await _notificationService.getDevicePushToken();
    if (token == null || token.trim().isEmpty) {
      return;
    }
    await _userService.removeDevicePushToken(uid: current.uid, token: token);
    _removeCurrentUserPushTokenState(token: token);
  }

  Future<void> _primeDisplayNotificationPermission() async {
    final current = _currentUser;
    if (current == null || current.isAdmin) {
      return;
    }
    await _notificationService.requestDisplayPermissionsIfNeeded();
  }

  Future<AppUser> _loadProfileForAuthUser(User authUser) async {
    try {
      return await _resolveProfileForAuthUser(authUser);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'AppSessionController._loadProfileForAuthUser first attempt failed for ${authUser.uid}: ${error.code} ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      final refreshedUser = await _authService.ensureFreshSession(authUser);
      return _resolveProfileForAuthUser(refreshedUser);
    }
  }

  Future<AppUser> _resolveProfileForAuthUser(User authUser) async {
    final existing = await _userService.getUserById(authUser.uid);
    if (existing != null) {
      final normalizedParentName = existing.parentName.trim().isNotEmpty
          ? existing.parentName.trim()
          : (authUser.displayName ?? '').trim();
      final normalizedEmail =
          authUser.email?.trim().toLowerCase() ?? existing.email;
      if (normalizedEmail != existing.email ||
          normalizedParentName != existing.parentName) {
        final synced = existing.copyWith(
          email: normalizedEmail,
          parentName: normalizedParentName,
        );
        await _userService.updateUser(synced);
        return synced;
      }
      return existing;
    }

    return _userService.upsertFromAuthUser(
      authUser,
      role: AppUserRole.user,
      parentName: authUser.displayName ?? '',
      phone: '',
      address: '',
    );
  }

  String _mapAuthError(
    FirebaseAuthException error, {
    bool registerFlow = false,
  }) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 8 karakter.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
      default:
        return registerFlow
            ? 'Pendaftaran gagal. Silakan coba lagi.'
            : 'Login gagal. Silakan coba lagi.';
    }
  }

  String _mapLoginAuthError(FirebaseAuthException error, {bool admin = false}) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return admin
            ? 'Email admin atau password tidak cocok.'
            : 'Email atau password tidak cocok.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
      case 'operation-not-allowed':
        return 'Metode masuk ini belum tersedia.';
      default:
        return admin
            ? 'Login admin gagal. Silakan coba lagi.'
            : 'Login gagal. Silakan coba lagi.';
    }
  }

  String _mapBackendError(
    FirebaseException error, {
    bool registerFlow = false,
    bool admin = false,
  }) {
    switch (error.code) {
      case 'permission-denied':
        return 'Akun ini belum punya akses ke data yang dibutuhkan.';
      case 'unavailable':
        return 'Layanan sedang tidak tersedia. Coba lagi beberapa saat.';
      case 'failed-precondition':
        return 'Layanan belum siap. Coba lagi nanti.';
      case 'not-found':
        return 'Data yang dibutuhkan belum ditemukan.';
      default:
        if (registerFlow) {
          return 'Akun berhasil dibuat, tetapi data profil belum bisa disimpan.';
        }
        return admin
            ? 'Login admin berhasil, tetapi data akun admin belum bisa dimuat.'
            : 'Login berhasil, tetapi data akun belum bisa dimuat.';
    }
  }

  String _mapProfileError(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'Email sudah dipakai akun lain.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'requires-recent-login':
        return 'Untuk mengubah email, silakan login ulang terlebih dahulu.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi.';
      default:
        return 'Perubahan profil belum bisa disimpan. Silakan coba lagi.';
    }
  }

  String _mapChangePasswordError(FirebaseAuthException error) {
    switch (error.code) {
      case 'weak-password':
        return 'Password baru terlalu lemah. Gunakan minimal 8 karakter.';
      case 'requires-recent-login':
        return 'Sesi login sudah terlalu lama. Silakan login ulang lalu coba lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
        return 'Password saat ini tidak cocok.';
      default:
        return 'Password gagal diperbarui. Silakan coba lagi.';
    }
  }

  String _mapLogoutError(FirebaseAuthException error) {
    switch (error.code) {
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Gagal keluar dari akun.';
      case 'too-many-requests':
        return 'Permintaan terlalu banyak. Coba keluar lagi beberapa saat.';
      default:
        return 'Gagal keluar dari akun. Silakan coba lagi.';
    }
  }

  String _buildChildId() => 'child-${DateTime.now().millisecondsSinceEpoch}';

  void _updateCurrentUserPushTokenState({required String token}) {
    final current = _currentUser;
    final normalizedToken = token.trim();
    if (current == null || normalizedToken.isEmpty) {
      return;
    }
    final nextTokens = <String>{
      ...current.devicePushTokens
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty),
      normalizedToken,
    }.toList(growable: false);
    _currentUser = current.copyWith(
      devicePushTokens: nextTokens,
      devicePushTokenUpdatedAtIso: DateTime.now().toIso8601String(),
    );
  }

  void _removeCurrentUserPushTokenState({required String token}) {
    final current = _currentUser;
    final normalizedToken = token.trim();
    if (current == null || normalizedToken.isEmpty) {
      return;
    }
    _currentUser = current.copyWith(
      devicePushTokens: current.devicePushTokens
          .where((item) => item.trim() != normalizedToken)
          .toList(growable: false),
      devicePushTokenUpdatedAtIso: DateTime.now().toIso8601String(),
    );
  }

  int _compareSchedules(CareSchedule left, CareSchedule right) {
    if (left.isCheckup && right.isCheckup) {
      final leftTime =
          left.scheduledAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final rightTime =
          right.scheduledAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return leftTime.compareTo(rightTime);
    }
    if (left.isCheckup != right.isCheckup) {
      return left.isCheckup ? -1 : 1;
    }
    return left.primaryLabel.toLowerCase().compareTo(
      right.primaryLabel.toLowerCase(),
    );
  }
}

class AppSessionScope extends InheritedNotifier<AppSessionController> {
  const AppSessionScope({
    required AppSessionController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppSessionController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSessionScope>();
    assert(scope != null, 'AppSessionScope tidak ditemukan di tree.');
    return scope!.notifier!;
  }
}
