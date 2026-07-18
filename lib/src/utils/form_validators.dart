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

  static String? personName(String? value, {required String label}) {
    final required = requiredField(value, label: label);
    if (required != null) {
      return required;
    }

    final normalized = value!.trim();
    if (normalized.length < 2) {
      return '$label minimal 2 karakter.';
    }

    final namePattern = RegExp(r"^[A-Za-zÀ-ÿ'. -]+$");
    if (!namePattern.hasMatch(normalized)) {
      return '$label hanya boleh berisi huruf dan tanda baca umum.';
    }
    return null;
  }

  static String? phone(String? value) {
    final required = requiredField(value, label: 'No. HP');
    if (required != null) {
      return required;
    }

    final normalized = value!
        .trim()
        .replaceAll(RegExp(r'[\s\-()]'), '')
        .replaceFirst('+62', '62');
    final phonePattern = RegExp(r'^(?:62|0)8[0-9]{8,11}$');
    if (!phonePattern.hasMatch(normalized)) {
      return 'Format No. HP tidak valid.';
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
    if (number < 36.5 || number > 50) {
      return 'Suhu tubuh harus di rentang 36.5-50 C.';
    }
    return null;
  }

  static String? username(String? value) {
    final required = requiredField(value, label: 'Username');
    if (required != null) {
      return required;
    }

    final trimmed = value!.trim();
    if (trimmed.length < 3) {
      return 'Username minimal 3 karakter.';
    }

    final usernamePattern = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!usernamePattern.hasMatch(trimmed)) {
      return 'Username hanya boleh berisi huruf, angka, dan underscore.';
    }
    return null;
  }
}
