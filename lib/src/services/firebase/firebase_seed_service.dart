import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../firebase_options.dart';
import '../../models/app_user.dart';
import 'firestore_content_service.dart';
import 'firestore_user_service.dart';

class FirebaseSeedService {
  const FirebaseSeedService();

  Future<void> seed() async {
    try {
      await _ensureDemoAdminAndContent();
    } catch (_) {}
    try {
      await _ensureDemoUser();
    } catch (_) {}
  }

  Future<void> _ensureDemoAdminAndContent() async {
    await _ensureAuthUser(
      email: 'admin@seizuretrack.test',
      password: 'Admin12345!',
      role: AppUserRole.admin,
      parentName: 'Admin Seizure-Track',
      phone: '-',
      address: 'Panel Admin Lokal',
      seedContent: true,
    );
  }

  Future<void> _ensureDemoUser() async {
    await _ensureAuthUser(
      email: 'orangtua@seizuretrack.test',
      password: 'User12345!',
      role: AppUserRole.user,
      parentName: 'Orang Tua Demo',
      phone: '081234567890',
      address: 'Bandung, Jawa Barat',
      childProfiles: const [
        ChildProfile(
          id: 'child-demo-1',
          name: 'Alya Demo',
          birthDate: '12 Mei 2021',
          gender: 'Perempuan',
          allergyHistory: 'Tidak ada',
        ),
      ],
      activeChildId: 'child-demo-1',
    );
  }

  Future<void> _ensureAuthUser({
    required String email,
    required String password,
    required String role,
    required String parentName,
    required String phone,
    required String address,
    List<ChildProfile> childProfiles = const [],
    String? activeChildId,
    bool seedContent = false,
  }) async {
    final appName = 'seed-$role-${DateTime.now().microsecondsSinceEpoch}';
    final secondaryApp = await Firebase.initializeApp(
      name: appName,
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
    final secondaryFirestore = FirebaseFirestore.instanceFor(app: secondaryApp);
    final userService = FirestoreUserService(secondaryFirestore, secondaryAuth);
    final contentService = FirestoreContentService(
      secondaryFirestore,
      secondaryAuth,
    );

    try {
      UserCredential? credential;
      try {
        credential = await secondaryAuth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (error) {
        if (error.code == 'email-already-in-use') {
          try {
            credential = await secondaryAuth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
          } on FirebaseAuthException {
            return;
          }
        } else {
          rethrow;
        }
      }

      final user = credential.user;
      if (user == null) {
        return;
      }
      await user.getIdToken(true);

      await userService.upsertFromAuthUser(
        user,
        role: role,
        parentName: parentName,
        phone: phone,
        address: address,
        childProfiles: childProfiles,
        activeChildId: activeChildId,
      );

      if (seedContent) {
        await contentService.ensureDefaults();
      }
    } finally {
      await secondaryAuth.signOut();
      await secondaryApp.delete();
    }
  }
}
