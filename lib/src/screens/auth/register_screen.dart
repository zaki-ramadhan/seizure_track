import 'package:flutter/material.dart';

import '../../utils/form_validators.dart';
import '../../state/app_session.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../dashboard/dashboard_screen.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  static const routeName = '/register';

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _parentNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _childNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _parentNameController.dispose();
    _emailController.dispose();
    _childNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _register();
  }

  Future<void> _register() async {
    setState(() {
      _isSubmitting = true;
    });

    final session = AppSessionScope.of(context);
    final message = await session.register(
      parentName: _parentNameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      childName: _childNameController.text,
      phone: _phoneController.text,
      address: _addressController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSubmitting = false;
    });
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    Navigator.pushReplacementNamed(context, DashboardScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Daftar',
      showNotificationAction: false,
      fallbackRoute: WelcomeScreen.routeName,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            HeroInfoCard(
              title: 'Mulai catat dengan lebih terstruktur',
              description:
                  'Siapkan data dasar orang tua dan anak agar edukasi, panduan, dan pengingat terasa lebih relevan.',
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: Colors.white,
                  size: 42,
                ),
              ),
            ),
            const SizedBox(height: 20),
            SectionCard(
              child: Column(
                children: [
                  AppTextField(
                    label: 'Nama orang tua',
                    hintText: 'Ayah / Bunda',
                    controller: _parentNameController,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    validator: (value) => FormValidators.requiredField(
                      value,
                      label: 'Nama orang tua',
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Email',
                    hintText: 'orangtua@mail.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.mail_outline_rounded),
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Nama anak',
                    hintText: 'Nama lengkap anak',
                    controller: _childNameController,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.child_care_outlined),
                    validator: (value) =>
                        FormValidators.requiredField(value, label: 'Nama anak'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'No. HP',
                    hintText: '08xx-xxxx-xxxx',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.phone_outlined),
                    validator: (value) =>
                        FormValidators.requiredField(value, label: 'No. HP'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Alamat',
                    hintText: 'Alamat domisili',
                    controller: _addressController,
                    maxLines: 2,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.home_outlined),
                    validator: (value) =>
                        FormValidators.requiredField(value, label: 'Alamat'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password',
                    hintText: 'Minimal 8 karakter',
                    controller: _passwordController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    validator: FormValidators.password,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              label: 'Daftar Sekarang',
              loadingLabel: 'Sedang mendaftar...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Sudah punya akun?'),
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacementNamed(
                      context,
                      LoginScreen.routeName,
                    );
                  },
                  child: const Text('Masuk'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
