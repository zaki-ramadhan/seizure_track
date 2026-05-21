import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_content.dart';
import '../../services/device_notification_service.dart';
import '../../services/local_cache_service.dart';
import '../../state/app_content_controller.dart';
import '../../state/app_session.dart';
import '../../utils/app_feedback.dart';
import '../../widgets/app_buttons.dart';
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
    _notificationsFuture = _createNotificationsFuture();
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

  void _reloadNotifications() {
    setState(() {
      _notificationsFuture = _createNotificationsFuture();
    });
  }

  Future<void> _clearAllNotifications() async {
    final reminders = await _createNotificationsFuture();
    if (reminders.isEmpty || !mounted) {
      return;
    }
    await LocalCacheService().dismissReminderIds(
      reminders.map((item) => item.id).toList(growable: false),
    );
    if (!mounted) {
      return;
    }
    _reloadNotifications();
    await AppFeedback.success(context, 'Riwayat notifikasi berhasil dibersihkan.');
  }

  Future<void> _dismissNotification(ReminderItem item) async {
    await LocalCacheService().dismissReminderIds([item.id]);
    if (!mounted) {
      return;
    }
    _reloadNotifications();
    await AppFeedback.success(context, 'Notifikasi berhasil dihapus.');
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
                    if (reminders.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      AppSecondaryButton(
                        label: 'Bersihkan Semua',
                        icon: Icons.delete_sweep_rounded,
                        onPressed: _clearAllNotifications,
                      ),
                    ],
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
                          final item = filteredReminders[index];
                          return Dismissible(
                            key: ValueKey(item.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD94E4E),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            onDismissed: (_) {
                              _dismissNotification(item);
                            },
                            child: ReminderTile(item: item),
                          );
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
  ) async {
    final content = AppContentScope.of(context);
    final session = AppSessionScope.of(context);
    return DeviceNotificationService.instance.loadMergedInAppNotifications(
      user: session.currentUser,
      tipReminders: content.primaryReminders,
    );
  }

  Future<List<ReminderItem>> _createNotificationsFuture() {
    return _loadMergedNotifications();
  }
}
