import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/local_cache_service.dart';

enum SessionMode { user, admin }

class AppSessionController extends ChangeNotifier {
  AppSessionController(this._cacheService);

  final LocalCacheService _cacheService;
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
  List<ChildProfile> get childProfiles => _currentUser?.childProfiles ?? const [];
  ChildProfile? get activeChild => _currentUser?.activeChild;
  String? get activeChildId => activeChild?.id;
  String get childName => activeChild?.name ?? 'Belum ada anak aktif';
  String get childBirthDate => activeChild?.birthDate ?? '12 Mei 2021';
  String get childGender => activeChild?.gender ?? 'Perempuan';
  String get childAllergyHistory =>
      activeChild?.allergyHistory ?? 'Tidak ada';
  List<String> get childDiseaseIds => activeChild?.diseaseIds ?? const [];

  Future<void> load() async {
    try {
      final activeEmail = await _cacheService.getActiveEmail();
      final activeMode = await _cacheService.getActiveSessionMode();
      if (activeMode == 'admin') {
        _sessionMode = SessionMode.admin;
        _currentUser = await _getAdminUser();
      } else if (activeEmail != null) {
        _sessionMode = SessionMode.user;
        _currentUser = await _cacheService.getUserByEmail(activeEmail);
      }
    } catch (_) {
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
    required List<String> childDiseaseIds,
    required String phone,
    required String address,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final existingUser = await _cacheService.getUserByEmail(normalizedEmail);
    if (existingUser != null) {
      return 'Email sudah terdaftar. Silakan masuk atau gunakan email lain.';
    }

    final firstChild = ChildProfile(
      id: _buildChildId(),
      name: childName.trim(),
      diseaseIds: childDiseaseIds,
    );
    final user = AppUser(
      parentName: parentName.trim(),
      email: normalizedEmail,
      password: password.trim(),
      phone: phone.trim(),
      address: address.trim(),
      childProfiles: [firstChild],
      activeChildId: firstChild.id,
    );
    await _cacheService.saveUser(user);
    await _cacheService.saveActiveEmail(user.email);
    await _cacheService.saveActiveSessionMode('user');
    _currentUser = user;
    _sessionMode = SessionMode.user;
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
    await _cacheService.saveActiveSessionMode('user');
    _currentUser = storedUser;
    _sessionMode = SessionMode.user;
    notifyListeners();
    return true;
  }

  Future<bool> loginAdmin({
    required String email,
    required String password,
  }) async {
    final adminUser = await _getAdminUser();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail != adminUser.email.trim().toLowerCase() ||
        password.trim() != adminUser.password.trim()) {
      return false;
    }

    await _cacheService.saveActiveEmail(adminUser.email);
    await _cacheService.saveActiveSessionMode('admin');
    _currentUser = adminUser;
    _sessionMode = SessionMode.admin;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    await _cacheService.clearActiveSession();
    _currentUser = null;
    _sessionMode = null;
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String parentName,
    required String email,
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
      phone: phone.trim(),
      address: address.trim(),
    );

    await _cacheService.saveUser(updated, previousEmail: current.email);
    await _cacheService.saveActiveEmail(updated.email);
    await _cacheService.saveActiveSessionMode('user');
    _currentUser = updated;
    _sessionMode = SessionMode.user;
    notifyListeners();
    return null;
  }

  Future<String?> addChild({
    required String name,
    required List<String> diseaseIds,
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
      diseaseIds: diseaseIds,
      birthDate: birthDate.trim(),
      gender: gender.trim(),
      allergyHistory: allergyHistory.trim(),
    );
    final updatedChildren = [...current.childProfiles, child];
    final updated = current.copyWith(
      childProfiles: updatedChildren,
      activeChildId: child.id,
    );
    await _persistCurrentUser(updated);
    return null;
  }

  Future<String?> updateChild({
    required String childId,
    required String name,
    required List<String> diseaseIds,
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
                  diseaseIds: diseaseIds,
                  birthDate: birthDate.trim(),
                  gender: gender.trim(),
                  allergyHistory: allergyHistory.trim(),
                )
              : item,
        )
        .toList(growable: false);
    final updated = current.copyWith(childProfiles: updatedChildren);
    await _persistCurrentUser(updated);
    return null;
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
      activeChildId: nextActiveId,
    );
    await _persistCurrentUser(updated);
    return null;
  }

  Future<void> selectActiveChild(String childId) async {
    final current = _currentUser;
    if (current == null || !current.childProfiles.any((item) => item.id == childId)) {
      return;
    }
    final updated = current.copyWith(activeChildId: childId);
    await _persistCurrentUser(updated);
  }

  Future<String?> updateAdminProfile({
    required String adminName,
    required String email,
  }) async {
    final current = await _getAdminUser();
    final updated = current.copyWith(
      parentName: adminName.trim(),
      email: email.trim().toLowerCase(),
      address: 'Panel Admin Lokal',
      phone: '-',
      childProfiles: const [],
      activeChildId: null,
    );
    await _cacheService.saveAdminUser(updated);
    await _cacheService.saveActiveEmail(updated.email);
    _currentUser = updated;
    _sessionMode = SessionMode.admin;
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
    if (isAdmin) {
      await _cacheService.saveAdminUser(updated);
    } else {
      await _cacheService.saveUser(updated, previousEmail: current.email);
    }
    _currentUser = updated;
    _sessionMode = isAdmin ? SessionMode.admin : SessionMode.user;
    notifyListeners();
    return true;
  }

  Future<void> _persistCurrentUser(AppUser user) async {
    await _cacheService.saveUser(user, previousEmail: _currentUser?.email);
    await _cacheService.saveActiveEmail(user.email);
    await _cacheService.saveActiveSessionMode('user');
    _currentUser = user;
    _sessionMode = SessionMode.user;
    notifyListeners();
  }

  Future<AppUser> _getAdminUser() async {
    final stored = await _cacheService.getAdminUser();
    if (stored != null) {
      return stored;
    }
    final fallback = _buildDefaultAdminUser();
    await _cacheService.saveAdminUser(fallback);
    return fallback;
  }

  AppUser _buildDefaultAdminUser() {
    return const AppUser(
      parentName: 'Admin Konten',
      email: 'admin@seizuretrack.local',
      password: 'admin12345',
      phone: '-',
      address: 'Panel Admin Lokal',
    );
  }

  String _buildChildId() => 'child-${DateTime.now().millisecondsSinceEpoch}';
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
