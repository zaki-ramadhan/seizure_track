import 'package:flutter/material.dart';

import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../utils/form_validators.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class AdminAccountScreen extends StatefulWidget {
  const AdminAccountScreen({super.key});

  static const routeName = '/admin/account';

  @override
  State<AdminAccountScreen> createState() => _AdminAccountScreenState();
}

class _AdminAccountScreenState extends State<AdminAccountScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _profileLoading = false;
  bool _passwordLoading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = AppSessionScope.of(context);
    if (_nameController.text.isEmpty) {
      _nameController.text = session.parentName;
      _emailController.text = session.email;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _profileLoading = true;
    });
    final session = AppSessionScope.of(context);
    final message = await session.updateAdminProfile(
      adminName: _nameController.text,
      email: _emailController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _profileLoading = false;
    });
    if (message != null) {
      AppFeedback.error(context, message);
      return;
    }
    AppFeedback.success(context, 'Akun admin berhasil diperbarui.');
  }

  Future<void> _savePassword() async {
    if (!_passwordFormKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _passwordLoading = true;
    });
    final session = AppSessionScope.of(context);
    final changed = await session.changePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _passwordLoading = false;
    });
    if (!changed) {
      AppFeedback.error(context, 'Password saat ini tidak cocok.');
      return;
    }
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    AppFeedback.success(context, 'Password admin berhasil diperbarui.');
  }

  @override
  Widget build(BuildContext context) {
    return AdminShell(
      title: 'Akun Admin',
      bottomTab: AdminBottomTab.account,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengaturan akun admin',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Nama, email, dan password admin bisa diperbarui langsung dari aplikasi.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Profil Admin',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Form(
              key: _profileFormKey,
              child: Column(
                children: [
                  AppTextField(
                    label: 'Nama admin',
                    controller: _nameController,
                    isRequired: true,
                    validator: (value) =>
                        FormValidators.personName(value, label: 'Nama admin'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Email admin',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    isRequired: true,
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: 20),
                  AppPrimaryButton(
                    label: 'Simpan Profil',
                    loadingLabel: 'Menyimpan profil...',
                    isLoading: _profileLoading,
                    backgroundColor: AppColors.adminPrimary,
                    onPressed: _saveProfile,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Ganti Password',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Form(
              key: _passwordFormKey,
              child: Column(
                children: [
                  AppTextField(
                    label: 'Password saat ini',
                    controller: _currentPasswordController,
                    obscureText: true,
                    isRequired: true,
                    validator: FormValidators.password,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password baru',
                    controller: _newPasswordController,
                    obscureText: true,
                    isRequired: true,
                    validator: FormValidators.password,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Konfirmasi password baru',
                    controller: _confirmPasswordController,
                    obscureText: true,
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Konfirmasi password baru wajib diisi.';
                      }
                      if (value.trim() != _newPasswordController.text.trim()) {
                        return 'Konfirmasi password baru tidak cocok.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  AppPrimaryButton(
                    label: 'Perbarui Password',
                    loadingLabel: 'Memperbarui password...',
                    isLoading: _passwordLoading,
                    backgroundColor: AppColors.adminPrimary,
                    onPressed: _savePassword,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
