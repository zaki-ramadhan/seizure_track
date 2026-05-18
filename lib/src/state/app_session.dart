import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/local_cache_service.dart';

class AppSessionController extends ChangeNotifier {
  AppSessionController(this._cacheService);

  final LocalCacheService _cacheService;
  AppUser? _currentUser;
  bool _isInitialized = false;

  AppUser? get currentUser => _currentUser;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _currentUser != null;

  String get parentName => _currentUser?.parentName.trim().isNotEmpty == true
      ? _currentUser!.parentName
      : 'Ayah / Bunda';
  String get childName => _currentUser?.childName ?? 'Anak Pertama';
  String get email => _currentUser?.email ?? 'orangtua@mail.com';
  String get phone => _currentUser?.phone ?? '08xx-xxxx-xxxx';
  String get address => _currentUser?.address ?? 'Bandung, Jawa Barat';
  String get childBirthDate => _currentUser?.childBirthDate ?? '12 Mei 2021';
  String get childGender => _currentUser?.childGender ?? 'Perempuan';
  String get childAllergyHistory =>
      _currentUser?.childAllergyHistory ?? 'Tidak ada';

  Future<void> load() async {
    final activeEmail = await _cacheService.getActiveEmail();
    if (activeEmail != null) {
      _currentUser = await _cacheService.getUserByEmail(activeEmail);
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
    final normalizedEmail = email.trim().toLowerCase();
    final existingUser = await _cacheService.getUserByEmail(normalizedEmail);
    if (existingUser != null) {
      return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
    }

    final user = AppUser(
      parentName: parentName.trim(),
      email: normalizedEmail,
      password: password.trim(),
      childName: childName.trim(),
      phone: phone.trim(),
      address: address.trim(),
    );
    await _cacheService.saveUser(user);
    await _cacheService.saveActiveEmail(user.email);
    _currentUser = user;
    notifyListeners();
    return null;
  }

  Future<bool> login({required String email, required String password}) async {
    final storedUser = await _cacheService.getUserByEmail(email);
    if (storedUser == null) {
      return false;
    }

    final isMatch =
        storedUser.email.trim().toLowerCase() == email.trim().toLowerCase() &&
        storedUser.password == password.trim();
    if (!isMatch) {
      return false;
    }

    await _cacheService.saveActiveEmail(storedUser.email);
    _currentUser = storedUser;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    await _cacheService.clearActiveSession();
    _currentUser = null;
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String parentName,
    required String email,
    required String childName,
    required String phone,
    required String address,
  }) async {
    final current = _currentUser;
    if (current == null) {
      return 'Sesi pengguna tidak ditemukan.';
    }

    final normalizedEmail = email.trim().toLowerCase();
    final existingUser = await _cacheService.getUserByEmail(normalizedEmail);
    if (existingUser != null &&
        existingUser.email.trim().toLowerCase() !=
            current.email.trim().toLowerCase()) {
      return 'Email sudah dipakai akun lain.';
    }

    final updated = current.copyWith(
      parentName: parentName.trim(),
      email: normalizedEmail,
      childName: childName.trim(),
      phone: phone.trim(),
      address: address.trim(),
    );

    await _cacheService.saveUser(updated, previousEmail: current.email);
    await _cacheService.saveActiveEmail(updated.email);
    _currentUser = updated;
    notifyListeners();
    return null;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final current = _currentUser;
    if (current == null || current.password != currentPassword.trim()) {
      return false;
    }

    final updated = current.copyWith(password: newPassword.trim());
    await _cacheService.saveUser(updated, previousEmail: current.email);
    _currentUser = updated;
    notifyListeners();
    return true;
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
