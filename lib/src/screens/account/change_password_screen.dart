import 'package:flutter/material.dart';

import '../../state/app_session.dart';
import '../../utils/form_validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  static const routeName = '/account/change-password';

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final session = AppSessionScope.of(context);
    final success = await session.changePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSubmitting = false;
    });
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password saat ini tidak cocok.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password berhasil diperbarui.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Ubah Password',
      showNotificationAction: false,
      fallbackRoute: '/account',
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            SectionCard(
              child: Column(
                children: [
                  AppTextField(
                    label: 'Password saat ini',
                    hintText: 'Masukkan password lama',
                    controller: _currentPasswordController,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    validator: FormValidators.password,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password baru',
                    hintText: 'Minimal 8 karakter',
                    controller: _newPasswordController,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    validator: FormValidators.password,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Konfirmasi password baru',
                    hintText: 'Ulangi password baru',
                    controller: _confirmPasswordController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.verified_user_outlined),
                    validator: (value) {
                      final required = FormValidators.password(value);
                      if (required != null) {
                        return required;
                      }
                      if (value!.trim() != _newPasswordController.text.trim()) {
                        return 'Konfirmasi password tidak cocok.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              label: 'Simpan Password',
              loadingLabel: 'Menyimpan password...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
