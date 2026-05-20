import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../services/device_notification_service.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/app_text_fields.dart';
import '../../widgets/content_cards.dart';

class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});

  static const routeName = '/notifications/history';

  @override
  State<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _searchQuery = '';
  late Future<List<ReminderItem>> _notificationsFuture;
  bool _didLoadInitial = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadInitial) {
      return;
    }
    _didLoadInitial = true;
    _notificationsFuture = _loadMergedNotifications(context);
  }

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
    return AppShell(
      title: 'Riwayat Notifikasi',
      showNotificationAction: false,
      fallbackRoute: '/notifications',
      child: FutureBuilder<List<ReminderItem>>(
        future: _notificationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final reminders = snapshot.data ?? const <ReminderItem>[];
          final filteredReminders = reminders
              .where(_matchesReminder)
              .toList(growable: false);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Cari notifikasi',
                      hintText:
                          'Cari judul, isi, atau waktu notifikasi di sini...',
                      controller: _searchController,
                      prefixIcon: const Icon(Icons.search_rounded),
                      textInputAction: TextInputAction.search,
                      onChanged: _handleSearchChanged,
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
                                ? 'Belum ada riwayat notifikasi jadwal atau tips.'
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
          );
        },
      ),
    );
  }

  Future<List<ReminderItem>> _loadMergedNotifications(
    BuildContext context,
  ) async {
    final content = AppContentScope.of(context);
    final session = AppSessionScope.of(context);
    await DeviceNotificationService.instance.refreshInAppNotificationHistory(
      session.currentUser,
    );
    final scheduleItems =
        (await LocalCacheService().getScheduleNotificationHistoryMaps())
            .map(ReminderItem.fromJson)
            .toList(growable: false);
    final merged = <ReminderItem>[
      ...scheduleItems,
      ...content.primaryReminders,
    ];
    final deduped = <String, ReminderItem>{};
    for (final item in merged) {
      if (item.id.trim().isEmpty) {
        continue;
      }
      deduped[item.id] = item;
    }
    final items = deduped.values.toList(growable: false);
    items.sort((a, b) {
      final right =
          DateTime.tryParse(b.createdAtIso) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final left =
          DateTime.tryParse(a.createdAtIso) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });
    return items;
  }
}
