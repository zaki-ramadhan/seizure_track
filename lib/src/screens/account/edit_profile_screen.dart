import 'package:flutter/material.dart';

import '../../state/app_session.dart';
import '../../utils/form_validators.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  static const routeName = '/account/edit-profile';

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _parentNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _childNameController;
  bool _isInitialized = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _parentNameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _childNameController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInitialized) {
      return;
    }
    final session = AppSessionScope.of(context);
    _parentNameController.text = session.parentName;
    _emailController.text = session.email;
    _phoneController.text = session.phone;
    _addressController.text = session.address;
    _childNameController.text = session.childName;
    _isInitialized = true;
  }

  @override
  void dispose() {
    _parentNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _childNameController.dispose();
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
    final message = await session.updateProfile(
      parentName: _parentNameController.text,
      email: _emailController.text,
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil berhasil diperbarui.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Ubah Profil',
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
                    label: 'Nama anak',
                    hintText: 'Nama lengkap anak',
                    controller: _childNameController,
                    textInputAction: TextInputAction.done,
                    isRequired: true,
                    prefixIcon: const Icon(Icons.child_care_outlined),
                    validator: (value) =>
                        FormValidators.requiredField(value, label: 'Nama anak'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              label: 'Simpan Perubahan',
              loadingLabel: 'Menyimpan perubahan...',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
