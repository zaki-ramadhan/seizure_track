import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> register({
    required String email,
    required String password,
  }) {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
  }

  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Tidak ada pengguna yang sedang login.',
      );
    }
    await user.updateDisplayName(name.trim());
    await user.reload();
  }

  Future<void> updateEmail(String email) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Tidak ada pengguna yang sedang login.',
      );
    }
    await user.verifyBeforeUpdateEmail(email.trim().toLowerCase());
  }

  Future<User> ensureFreshSession(User user) async {
    await user.getIdToken(true);
    return _auth.currentUser ?? user;
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.trim().isEmpty) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Tidak ada pengguna yang sedang login.',
      );
    }

    final normalizedCurrentPassword = currentPassword?.trim() ?? '';
    if (normalizedCurrentPassword.isNotEmpty) {
      final credential = EmailAuthProvider.credential(
        email: email.trim(),
        password: normalizedCurrentPassword,
      );
      await user.reauthenticateWithCredential(credential);
    }

    await user.updatePassword(newPassword.trim());
  }

  Future<void> reloadCurrentUser() async {
    await _auth.currentUser?.reload();
  }
}
