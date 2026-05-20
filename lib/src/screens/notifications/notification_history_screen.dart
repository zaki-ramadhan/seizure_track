import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_text_fields.dart';
import '../../state/app_content_controller.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/content_cards.dart';

class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});

  static const routeName = '/notifications/history';

  @override
  State<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  static const _allFilter = 'all';

  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  String _selectedFilter = _allFilter;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      final normalized = value.trim().toLowerCase();
      if (_searchQuery == normalized) {
        return;
      }
      setState(() {
        _searchQuery = normalized;
      });
    });
  }

  bool _matchesReminder(ReminderItem item) {
    if (_selectedFilter != _allFilter && item.typeKey != _selectedFilter) {
      return false;
    }
    if (_searchQuery.isEmpty) {
      return true;
    }

    final haystacks = <String>[
      item.title,
      item.description,
      item.timeLabel,
      item.chipLabel,
    ];
    return haystacks.any((item) => item.toLowerCase().contains(_searchQuery));
  }

  @override
  Widget build(BuildContext context) {
    final content = AppContentScope.of(context);
    final reminders = content.primaryReminders;
    final filteredReminders = reminders
        .where(_matchesReminder)
        .toList(growable: false);

    return AppShell(
      title: 'Semua Notifikasi',
      showNotificationAction: false,
      fallbackRoute: '/notifications',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              children: [
                AppTextField(
                  label: 'Cari notifikasi',
                  hintText: 'Cari judul, isi, atau waktu pengingat disini...',
                  controller: _searchController,
                  prefixIcon: const Icon(Icons.search_rounded),
                  textInputAction: TextInputAction.search,
                  onChanged: _handleSearchChanged,
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _ReminderFilterChip(
                        label: 'Semua',
                        isSelected: _selectedFilter == _allFilter,
                        tint: AppColors.primary,
                        onTap: () {
                          setState(() {
                            _selectedFilter = _allFilter;
                          });
                        },
                      ),
                      _ReminderFilterChip(
                        label: 'Obat',
                        isSelected:
                            _selectedFilter == ReminderTypeCatalog.medicine,
                        tint: AppColors.success,
                        onTap: () {
                          setState(() {
                            _selectedFilter = ReminderTypeCatalog.medicine;
                          });
                        },
                      ),
                      _ReminderFilterChip(
                        label: 'Kontrol',
                        isSelected:
                            _selectedFilter == ReminderTypeCatalog.checkup,
                        tint: AppColors.warning,
                        onTap: () {
                          setState(() {
                            _selectedFilter = ReminderTypeCatalog.checkup;
                          });
                        },
                      ),
                      _ReminderFilterChip(
                        label: 'Tips',
                        isSelected: _selectedFilter == ReminderTypeCatalog.tip,
                        tint: AppColors.primaryDark,
                        onTap: () {
                          setState(() {
                            _selectedFilter = ReminderTypeCatalog.tip;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: filteredReminders.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                      AppEmptyState(
                        message: reminders.isEmpty
                            ? 'Belum ada riwayat notifikasi kejang demam.'
                            : 'Notifikasi yang dicari belum ditemukan.',
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: filteredReminders.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return ReminderTile(item: filteredReminders[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReminderFilterChip extends StatelessWidget {
  const _ReminderFilterChip({
    required this.label,
    required this.isSelected,
    required this.tint,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? tint.withValues(alpha: 0.14) : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected
                  ? tint.withValues(alpha: 0.5)
                  : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: isSelected ? tint : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
