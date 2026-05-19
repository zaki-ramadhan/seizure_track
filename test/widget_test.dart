import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_track/src/data/app_content.dart';
import 'package:seizure_track/src/models/app_user.dart';
import 'package:seizure_track/src/utils/form_validators.dart';

void main() {
  group('FormValidators.email', () {
    test('rejects invalid email format', () {
      expect(FormValidators.email('abc'), isNotNull);
      expect(FormValidators.email('abc@gmail'), isNotNull);
      expect(FormValidators.email('@gmail.com'), isNotNull);
    });

    test('accepts valid email format', () {
      expect(FormValidators.email('orangtua@mail.com'), isNull);
      expect(FormValidators.email('user@mail.co.id'), isNull);
    });
  });

  group('AppUser migration', () {
    test('migrates legacy child fields into child profile', () {
      final user = AppUser.fromJson({
        'uid': 'user-1',
        'role': AppUserRole.user,
        'parentName': 'Bunda',
        'email': 'bunda@mail.com',
        'phone': '081234567890',
        'address': 'Bandung',
        'childName': 'Alya',
        'childBirthDate': '12 Mei 2021',
        'childGender': 'Perempuan',
        'childAllergyHistory': 'Tidak ada',
      });

      expect(user.childProfiles, hasLength(1));
      expect(user.activeChild?.name, 'Alya');
      expect(user.activeChild?.birthDate, '12 Mei 2021');
    });
  });

  group('AppContentDefaults', () {
    test('contains core febrile seizure content', () {
      expect(AppContentDefaults.educationTopics, hasLength(3));
      expect(AppContentDefaults.guideSteps, isNotEmpty);
      expect(AppContentDefaults.reminders, isNotEmpty);
    });
  });
}
