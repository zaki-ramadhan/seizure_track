import 'package:flutter/material.dart';

import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';
import '../../widgets/disease_widgets.dart';
import '../account/manage_children_screen.dart';
import '../dashboard/dashboard_screen.dart';
import 'notification_history_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  static const routeName = '/notifications';

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String? _selectedDiseaseId;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
  }

  void _handleSearchChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_handleSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final session = AppSessionScope.of(context);
    final allowedIds = session.childDiseaseIds;
    final baseDiseases = content.diseases
        .where((item) => allowedIds.contains(item.id))
        .toList();
    final query = _searchController.text.trim().toLowerCase();
    final diseases = baseDiseases.where((item) {
      if (query.isEmpty) {
        return true;
      }
      return item.name.toLowerCase().contains(query);
    }).toList();
    if (diseases.isEmpty) {
      return AppShell(
        title: 'Notifikasi',
        showNotificationAction: false,
        bottomTab: AppBottomTab.notifications,
        fallbackRoute: DashboardScreen.routeName,
        child: Center(
          child: AppEmptyState(
            message: query.isNotEmpty
                ? 'Penyakit dengan kata kunci itu tidak ditemukan.'
                : 'Belum ada penyakit yang dipilih untuk anak.',
            actionLabel: query.isNotEmpty ? 'Kosongkan pencarian' : 'Lengkapi data anak',
            onAction: () {
              if (query.isNotEmpty) {
                _searchController.clear();
                return;
              }
              Navigator.pushNamed(context, ManageChildrenScreen.routeName);
            },
          ),
        ),
      );
    }
    final selectedDiseaseId = diseases.any((item) => item.id == _selectedDiseaseId)
        ? _selectedDiseaseId!
        : diseases.first.id;
    final selectedDisease = content.diseaseById(selectedDiseaseId);
    final reminders = content.remindersForDisease(selectedDiseaseId).take(3).toList();

    return AppShell(
      title: 'Notifikasi',
      showNotificationAction: false,
      bottomTab: AppBottomTab.notifications,
      fallbackRoute: DashboardScreen.routeName,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          DiseaseSearchField(controller: _searchController),
          const SizedBox(height: 12),
          DiseaseSelector(
            diseases: diseases,
            selectedDiseaseId: selectedDiseaseId,
            onSelected: (value) {
              setState(() {
                _selectedDiseaseId = value;
              });
            },
          ),
          const SizedBox(height: 12),
          Text(
            selectedDisease.name,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Pesan dan pengingat untuk ${selectedDisease.name.toLowerCase()}.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (reminders.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: AppEmptyState(
                message: 'Belum ada notifikasi untuk ${selectedDisease.name}.',
                padding: EdgeInsets.zero,
              ),
            )
          else
            ...reminders.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ReminderTile(item: item),
              ),
            ),
          const SizedBox(height: 24),
          AppPrimaryButton(
            label: 'Lihat Semua Notifikasi',
            onPressed: () {
              Navigator.pushNamed(
                context,
                NotificationHistoryScreen.routeName,
                arguments: selectedDiseaseId,
              );
            },
          ),
        ],
      ),
    );
  }
}
