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

  group('FormValidators.temperature', () {
    test('rejects temperature below 36.5', () {
      expect(FormValidators.temperature('36.4'), isNotNull);
      expect(FormValidators.temperature('35.0'), isNotNull);
    });

    test('rejects temperature above 50.0', () {
      expect(FormValidators.temperature('50.1'), isNotNull);
    });

    test('rejects invalid number format', () {
      expect(FormValidators.temperature('abc'), isNotNull);
    });

    test('accepts valid temperature between 36.5 and 50.0', () {
      expect(FormValidators.temperature('36.5'), isNull);
      expect(FormValidators.temperature('37.5'), isNull);
      expect(FormValidators.temperature('40.0 °C'), isNull);
      expect(FormValidators.temperature('38,5'), isNull);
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
      expect(AppContentDefaults.educationTopics, hasLength(2));
      expect(AppContentDefaults.guideSteps, isNotEmpty);
      expect(AppContentDefaults.reminders, isNotEmpty);
    });
  });
}
