import 'package:flutter/material.dart';

import '../auth/welcome_screen.dart';
import '../../state/app_content_controller.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'manage_children_screen.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  static const routeName = '/account';

  @override
  Widget build(BuildContext context) {
    final session = AppSessionScope.of(context);
    return AppShell(
      title: 'Akun',
      bottomTab: AppBottomTab.account,
      fallbackRoute: '/dashboard',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _ProfileSummaryCard(session: session),
          const SizedBox(height: 18),
          _ProfileSection(session: session),
          const SizedBox(height: 14),
          _ChildSection(session: session),
          const SizedBox(height: 14),
          _PreferenceSection(
            onEditProfile: () {
              Navigator.pushNamed(context, EditProfileScreen.routeName);
            },
            onManageChildren: () {
              Navigator.pushNamed(context, ManageChildrenScreen.routeName);
            },
            onChangePassword: () {
              Navigator.pushNamed(context, ChangePasswordScreen.routeName);
            },
            onLogout: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) {
                  return AlertDialog(
                    title: const Text('Keluar akun'),
                    content: const Text('Apakah Anda yakin ingin keluar akun?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Batal'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('Keluar'),
                      ),
                    ],
                  );
                },
              );

              if (confirmed != true || !context.mounted) {
                return;
              }

              await session.logout();
              if (!context.mounted) {
                return;
              }
              Navigator.pushNamedAndRemoveUntil(
                context,
                WelcomeScreen.routeName,
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({required this.session});

  final AppSessionController session;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.secondary, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.parentName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  session.email,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.session});

  final AppSessionController session;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Data Pengguna'),
          const SizedBox(height: 14),
          _InfoRow(label: 'Nama', value: session.parentName),
          const SizedBox(height: 12),
          _InfoRow(label: 'Email', value: session.email),
          const SizedBox(height: 12),
          _InfoRow(label: 'No. HP', value: session.phone),
          const SizedBox(height: 12),
          _InfoRow(label: 'Alamat', value: session.address),
        ],
      ),
    );
  }
}

class _ChildSection extends StatelessWidget {
  const _ChildSection({required this.session});

  final AppSessionController session;

  @override
  Widget build(BuildContext context) {
    final activeChild = session.activeChild;
    final childCount = session.childProfiles.length;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: _SectionTitle(title: 'Data Anak')),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, ManageChildrenScreen.routeName);
                },
                child: const Text('Kelola'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _InfoRow(label: 'Jumlah Anak', value: '$childCount anak'),
          const SizedBox(height: 12),
          _InfoRow(
            label: 'Anak Aktif',
            value: activeChild?.name ?? 'Belum ada anak aktif',
          ),
          const SizedBox(height: 12),
          _InfoRow(label: 'Nama Anak', value: session.childName),
          const SizedBox(height: 12),
          _DiseaseListRow(
            diseaseIds: session.childDiseaseIds,
          ),
          const SizedBox(height: 12),
          _InfoRow(label: 'Tanggal Lahir', value: session.childBirthDate),
          const SizedBox(height: 12),
          _InfoRow(label: 'Jenis Kelamin', value: session.childGender),
          const SizedBox(height: 12),
          _InfoRow(label: 'Riwayat Alergi', value: session.childAllergyHistory),
        ],
      ),
    );
  }
}

class _DiseaseListRow extends StatelessWidget {
  const _DiseaseListRow({required this.diseaseIds});

  final List<String> diseaseIds;

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final labels = diseaseIds.isEmpty
        ? ['Belum dipilih']
        : diseaseIds.map((id) => content.diseaseById(id).name).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            'Penyakit',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: labels
                .map((label) => _MiniChip(label: label))
                .toList(growable: false),
          ),
        ),
      ],
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PreferenceSection extends StatelessWidget {
  const _PreferenceSection({
    required this.onEditProfile,
    required this.onManageChildren,
    required this.onChangePassword,
    required this.onLogout,
  });

  final VoidCallback onEditProfile;
  final VoidCallback onManageChildren;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Pengaturan Akun'),
          const SizedBox(height: 14),
          _ActionRow(
            icon: Icons.edit_outlined,
            title: 'Ubah profil',
            onTap: onEditProfile,
          ),
          const SizedBox(height: 10),
          _ActionRow(
            icon: Icons.groups_rounded,
            title: 'Kelola data anak',
            onTap: onManageChildren,
          ),
          const SizedBox(height: 10),
          _ActionRow(
            icon: Icons.lock_outline_rounded,
            title: 'Ubah password',
            onTap: onChangePassword,
          ),
          const SizedBox(height: 10),
          _ActionRow(
            icon: Icons.logout_rounded,
            title: 'Keluar akun',
            onTap: onLogout,
            danger: true,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: color.withValues(alpha: 0.08),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color),
          ],
        ),
      ),
    );
  }
}
