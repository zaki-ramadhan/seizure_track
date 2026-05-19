import 'package:flutter/material.dart';

import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_feedback.dart';
import '../../utils/form_validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../auth/welcome_screen.dart';
import 'admin_dashboard_screen.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  static const routeName = '/admin/login';

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AppFeedback.showQueuedIfAny(context);
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
    final message = await session.loginAdmin(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });

    if (message != null) {
      AppFeedback.error(context, message);
      return;
    }

    AppFeedback.queueSuccess('Berhasil masuk ke panel admin.');
    Navigator.pushReplacementNamed(context, AdminDashboardScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Masuk Admin',
      showNotificationAction: false,
      fallbackRoute: WelcomeScreen.routeName,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            HeroInfoCard(
              title: 'Panel Admin Konten',
              description:
                  'Kelola materi edukasi, langkah panduan, dan notifikasi pasien dari satu tempat.',
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFD),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Mode admin dibuat berbeda tipis dari sisi klien: warna lebih tegas, fokus ke daftar konten dan pengelolaan isi aplikasi.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SectionCard(
              child: Column(
                children: [
                  AppTextField(
                    label: 'Email admin',
                    hintText: 'admin@seizuretrack.local',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.alternate_email_rounded),
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password admin',
                    hintText: 'Masukkan password admin',
                    controller: _passwordController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.admin_panel_settings_outlined),
                    validator: FormValidators.password,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              label: 'Masuk ke Panel',
              loadingLabel: 'Membuka panel admin...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
