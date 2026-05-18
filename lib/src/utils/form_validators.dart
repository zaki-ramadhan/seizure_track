class FormValidators {
  const FormValidators._();

  static String? requiredField(String? value, {required String label}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  static String? email(String? value) {
    final required = requiredField(value, label: 'Email');
    if (required != null) {
      return required;
    }

    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(value!.trim())) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  static String? password(String? value) {
    final required = requiredField(value, label: 'Password');
    if (required != null) {
      return required;
    }

    if (value!.trim().length < 8) {
      return 'Password minimal 8 karakter.';
    }
    return null;
  }

  static String? temperature(String? value) {
    final required = requiredField(value, label: 'Suhu tubuh');
    if (required != null) {
      return required;
    }

    final normalized = value!.trim().replaceAll(',', '.').replaceAll('°C', '');
    final number = double.tryParse(normalized.trim());
    if (number == null) {
      return 'Suhu tubuh harus berupa angka.';
    }
    if (number < 35 || number > 45) {
      return 'Suhu tubuh harus di rentang 35-45 C.';
    }
    return null;
  }
}
