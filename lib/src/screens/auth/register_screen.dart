import 'package:flutter/material.dart';

import '../../utils/app_feedback.dart';
import '../../utils/form_validators.dart';
import '../../state/app_session.dart';
import '../../state/app_content_controller.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';
import '../dashboard/dashboard_screen.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  static const routeName = '/register';
  static const _heroImagePath = 'assets/img/children.png';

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
  Set<String> _selectedDiseaseIds = {};
  bool _submitted = false;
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
    setState(() {
      _submitted = true;
    });
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedDiseaseIds.isEmpty) {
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
      childDiseaseIds: _selectedDiseaseIds.toList(growable: false),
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
      AppFeedback.error(context, message);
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
              child: Image.asset(
                RegisterScreen._heroImagePath,
                width: 98,
                height: 98,
                fit: BoxFit.contain,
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
            DiseaseMultiSelect(
              diseases: AppContentScope.of(context).diseases,
              selectedIds: _selectedDiseaseIds,
              isRequired: true,
              onChanged: (value) {
                setState(() {
                  _selectedDiseaseIds = value;
                });
              },
            ),
            if (_submitted && _selectedDiseaseIds.isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Pilih minimal satu penyakit anak.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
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
