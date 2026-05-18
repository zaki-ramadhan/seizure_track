import 'package:flutter/material.dart';

import '../../utils/form_validators.dart';
import '../../state/app_session.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';
import '../dashboard/dashboard_screen.dart';
import 'register_screen.dart';
import 'welcome_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static const routeName = '/login';

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _login();
  }

  Future<void> _login() async {
    setState(() {
      _isSubmitting = true;
    });

    final session = AppSessionScope.of(context);
    final success = await session.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSubmitting = false;
    });
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Email atau password tidak cocok, atau akun belum terdaftar.',
          ),
        ),
      );
      return;
    }

    Navigator.pushReplacementNamed(context, DashboardScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Masuk',
      showNotificationAction: false,
      fallbackRoute: WelcomeScreen.routeName,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            HeroInfoCard(
              title: 'Pantau kondisi anak dengan rapi',
              description:
                  'Masuk untuk membuka ringkasan kejadian, materi edukasi, dan jadwal penting dalam satu aplikasi.',
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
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
                    label: 'Email',
                    hintText: 'ayahbunda@mail.com',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.mail_outline_rounded),
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password',
                    hintText: 'Masukkan password',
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
              label: 'Masuk',
              loadingLabel: 'Sedang masuk...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Belum punya akun?'),
                TextButton(
                  onPressed: () {
                    Navigator.pushNamed(context, RegisterScreen.routeName);
                  },
                  child: const Text('Daftar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
