import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/app_user.dart';
import '../models/care_schedule.dart';
import '../data/app_content.dart';
import 'local_cache_service.dart';

enum DeviceNotificationPermissionStatus {
  granted,
  limited,
  denied,
  unavailable,
}

class DeviceNotificationService {
  DeviceNotificationService._();

  static final DeviceNotificationService instance =
      DeviceNotificationService._();

  static const _medicineChannelId = 'medicine_schedule_channel';
  static const _checkupChannelId = 'checkup_schedule_channel';
  static const _defaultNotificationIcon = 'notification_icon';
  static const _largeNotificationIcon = DrawableResourceAndroidBitmap(
    'notification_large_icon',
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final LocalCacheService _cacheService = LocalCacheService();
  bool _isInitialized = false;
  bool _isPluginReady = false;
  bool _canUseExactAlarms = false;
  String? _lastInitializationError;

  Future<void> initialize() async {
    if (_isInitialized && _isPluginReady) {
      return;
    }

    tz.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.local);
    }

    const androidSettings = AndroidInitializationSettings(
      _defaultNotificationIcon,
    );
    const darwinSettings = DarwinInitializationSettings();
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
      );
      _isPluginReady = true;
      _isInitialized = true;
      _canUseExactAlarms = false;
      _lastInitializationError = null;
    } catch (error, stackTrace) {
      debugPrint('DeviceNotificationService.initialize failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      _lastInitializationError = error.toString();
      _isPluginReady = false;
      _isInitialized = false;
    }
  }

  Future<DeviceNotificationPermissionStatus>
  requestPermissionsIfNeeded() async {
    await initialize();
    if (!_isPluginReady) {
      return DeviceNotificationPermissionStatus.unavailable;
    }

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final androidEnabled = await android.areNotificationsEnabled();
      if (androidEnabled != true) {
        final requestedNotifications =
            await android.requestNotificationsPermission();
        if (requestedNotifications != true) {
          return DeviceNotificationPermissionStatus.denied;
        }
        final enabledAfterRequest = await android.areNotificationsEnabled();
        if (enabledAfterRequest != true) {
          return DeviceNotificationPermissionStatus.denied;
        }
      }

      final exactAlarmRequested = await android.requestExactAlarmsPermission();
      _canUseExactAlarms = exactAlarmRequested == true;
      if (exactAlarmRequested == false) {
        return DeviceNotificationPermissionStatus.limited;
      }
      return DeviceNotificationPermissionStatus.granted;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      final iosGranted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return iosGranted == true
          ? DeviceNotificationPermissionStatus.granted
          : DeviceNotificationPermissionStatus.denied;
    }

    return DeviceNotificationPermissionStatus.granted;
  }

  String? get lastInitializationError => _lastInitializationError;

  Future<List<ReminderItem>> loadMergedInAppNotifications({
    required AppUser? user,
    required List<ReminderItem> tipReminders,
  }) async {
    await refreshInAppNotificationHistory(user);
    final dismissedIds = (await _cacheService.getDismissedReminderIds()).toSet();
    final scheduleItems = (await _cacheService.getScheduleNotificationHistoryMaps())
        .map(ReminderItem.fromJson)
        .toList(growable: false);
    final merged = <ReminderItem>[
      ...scheduleItems,
      ...tipReminders,
    ];
    final deduped = <String, ReminderItem>{};
    for (final item in merged) {
      if (item.id.trim().isEmpty || dismissedIds.contains(item.id)) {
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

  Future<int> loadUnreadInAppNotificationCount({
    required AppUser? user,
    required List<ReminderItem> tipReminders,
  }) async {
    final items = await loadMergedInAppNotifications(
      user: user,
      tipReminders: tipReminders,
    );
    return _cacheService.getUnreadReminderCount(
      items.map((item) => item.id).toList(growable: false),
    );
  }

  Future<void> refreshInAppNotificationHistory(AppUser? user) async {
    try {
      await initialize();
      await _syncInAppNotificationHistory(user);
    } catch (error, stackTrace) {
      debugPrint(
        'DeviceNotificationService.refreshInAppNotificationHistory failed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> syncForUser(AppUser? user) async {
    try {
      await initialize();
      await refreshInAppNotificationHistory(user);
      if (!_isPluginReady) {
        return;
      }
      await cancelAllCareScheduleNotifications();
      if (user == null || user.isAdmin) {
        return;
      }

      for (final schedule in user.careSchedules) {
        try {
          await _scheduleEntry(schedule, user.childProfiles);
        } catch (error, stackTrace) {
          debugPrint(
            'DeviceNotificationService.syncForUser failed scheduling ${schedule.id}: $error',
          );
          debugPrintStack(stackTrace: stackTrace);
        }
      }
    } catch (error, stackTrace) {
      debugPrint('DeviceNotificationService.syncForUser failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> cancelAllCareScheduleNotifications() async {
    await initialize();
    if (!_isPluginReady) {
      return;
    }
    try {
      await _plugin.cancelAll();
    } catch (error, stackTrace) {
      debugPrint(
        'DeviceNotificationService.cancelAllCareScheduleNotifications failed: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _scheduleEntry(
    CareSchedule schedule,
    List<ChildProfile> childProfiles,
  ) async {
    String? childName;
    for (final child in childProfiles) {
      if (child.id == schedule.childId) {
        childName = child.name;
        break;
      }
    }
    if (schedule.isCheckup) {
      final scheduledAt = schedule.scheduledAt;
      if (scheduledAt == null || !scheduledAt.isAfter(DateTime.now())) {
        return;
      }
      final title = _buildCheckupTitle(schedule, childName);
      final body = _buildCheckupBody(schedule, childName, scheduledAt);
      await _plugin.zonedSchedule(
        id: _stableId('${schedule.id}-checkup'),
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(scheduledAt, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _checkupChannelId,
            'Jadwal kontrol dokter',
            channelDescription: 'Pengingat jadwal kontrol dokter anak',
            icon: _defaultNotificationIcon,
            importance: Importance.max,
            priority: Priority.high,
            largeIcon: _largeNotificationIcon,
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: _androidScheduleMode,
      );
      return;
    }

    for (var index = 0; index < schedule.reminderTimes.length; index++) {
      final time = _parseTime(schedule.reminderTimes[index]);
      if (time == null) {
        continue;
      }
      final title = _buildMedicineTitle(schedule, childName);
      final body = _buildMedicineBody(schedule, childName);
      await _plugin.zonedSchedule(
        id: _stableId('${schedule.id}-medicine-$index'),
        title: title,
        body: body,
        scheduledDate: _nextInstanceOfTime(time.hour, time.minute),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _medicineChannelId,
            'Jadwal obat anak',
            channelDescription: 'Pengingat konsumsi obat anak',
            icon: _defaultNotificationIcon,
            importance: Importance.max,
            priority: Priority.high,
            largeIcon: _largeNotificationIcon,
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: _androidScheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  AndroidScheduleMode get _androidScheduleMode => _canUseExactAlarms
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  String _buildCheckupTitle(CareSchedule schedule, String? childName) {
    final normalizedChildName = _normalizePersonName(childName);
    if (normalizedChildName != null) {
      return 'Pengingat kontrol $normalizedChildName';
    }
    final title = schedule.title.trim();
    return title.isEmpty
        ? 'Pengingat kontrol dokter'
        : _capitalizeSentence(title);
  }

  String _buildCheckupBody(
    CareSchedule schedule,
    String? childName,
    DateTime scheduledAt,
  ) {
    final normalizedChildName = _normalizePersonName(childName);
    final title = schedule.title.trim();
    final label = title.isEmpty ? 'kontrol dokter' : title.toLowerCase();
    final dateLabel =
        '${scheduledAt.day.toString().padLeft(2, '0')}/${scheduledAt.month.toString().padLeft(2, '0')}/${scheduledAt.year}';
    final timeLabel =
        '${scheduledAt.hour.toString().padLeft(2, '0')}.${scheduledAt.minute.toString().padLeft(2, '0')}';
    if (normalizedChildName != null) {
      return 'Jadwal $label untuk $normalizedChildName pada $dateLabel pukul $timeLabel.';
    }
    return 'Jadwal $label pada $dateLabel pukul $timeLabel.';
  }

  String _buildMedicineTitle(CareSchedule schedule, String? childName) {
    final normalizedChildName = _normalizePersonName(childName);
    if (normalizedChildName != null) {
      return 'Pengingat obat $normalizedChildName';
    }
    final medicineName = schedule.medicineName.trim();
    if (medicineName.isEmpty) {
      return 'Pengingat konsumsi obat';
    }
    return 'Pengingat ${_capitalizeSentence(medicineName)}';
  }

  String _buildMedicineBody(CareSchedule schedule, String? childName) {
    final normalizedChildName = _normalizePersonName(childName);
    final medicineName = _capitalizeSentence(schedule.medicineName.trim());
    final brandName = _capitalizeSentence(schedule.brandName.trim());
    final dosage = schedule.dosage.trim();

    final medicineLabel = medicineName.isNotEmpty
        ? medicineName
        : brandName.isNotEmpty
        ? brandName
        : 'obat sesuai jadwal';
    final brandFragment =
        brandName.isNotEmpty &&
            brandName.toLowerCase() != medicineName.toLowerCase()
        ? ' dengan merek $brandName'
        : '';
    final dosageFragment = dosage.isNotEmpty ? ' sebanyak $dosage' : '';

    if (normalizedChildName != null) {
      return 'Saatnya memberikan $medicineLabel$brandFragment$dosageFragment untuk $normalizedChildName.';
    }
    return 'Saatnya mengonsumsi $medicineLabel$brandFragment$dosageFragment.';
  }

  _HourMinute? _parseTime(String value) {
    final parts = value.trim().split(':');
    if (parts.length != 2) {
      return null;
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }
    return _HourMinute(hour, minute);
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  int _stableId(String raw) {
    var hash = 0;
    for (final codeUnit in raw.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> _syncInAppNotificationHistory(AppUser? user) async {
    if (user == null || user.isAdmin) {
      return;
    }

    final now = DateTime.now();
    final lastCursorIso = await _cacheService
        .getScheduleNotificationCursorIso();
    final lastCursor = DateTime.tryParse(lastCursorIso ?? '');
    final defaultWindowStart = now.subtract(const Duration(hours: 24));
    final minWindowStart = now.subtract(const Duration(days: 7));
    var windowStart = lastCursor ?? defaultWindowStart;
    if (windowStart.isBefore(minWindowStart)) {
      windowStart = minWindowStart;
    }

    final existingItems =
        (await _cacheService.getScheduleNotificationHistoryMaps())
            .map(ReminderItem.fromJson)
            .toList(growable: true);
    final existingIds = existingItems.map((item) => item.id).toSet();
    final generated = <ReminderItem>[];

    for (final schedule in user.careSchedules) {
      String? childName;
      for (final child in user.childProfiles) {
        if (child.id == schedule.childId) {
          childName = child.name;
          break;
        }
      }

      if (schedule.isCheckup) {
        final scheduledAt = schedule.scheduledAt;
        if (scheduledAt == null ||
            !scheduledAt.isAfter(windowStart) ||
            scheduledAt.isAfter(now)) {
          continue;
        }
        final id = _historyId(schedule.id, scheduledAt);
        if (existingIds.contains(id)) {
          continue;
        }
        generated.add(
          ReminderItem(
            id: id,
            title: _buildCheckupTitle(schedule, childName),
            description: _buildCheckupBody(schedule, childName, scheduledAt),
            timeLabel: _formatHistoryTimeLabel(scheduledAt),
            typeKey: schedule.typeKey,
            createdAtIso: scheduledAt.toIso8601String(),
          ),
        );
        continue;
      }

      for (final occurrence in _medicineOccurrencesBetween(
        schedule,
        windowStart,
        now,
      )) {
        final id = _historyId(schedule.id, occurrence);
        if (existingIds.contains(id)) {
          continue;
        }
        generated.add(
          ReminderItem(
            id: id,
            title: _buildMedicineTitle(schedule, childName),
            description: _buildMedicineBody(schedule, childName),
            timeLabel: _formatHistoryTimeLabel(occurrence),
            typeKey: schedule.typeKey,
            createdAtIso: occurrence.toIso8601String(),
          ),
        );
      }
    }

    if (generated.isEmpty) {
      await _cacheService.saveScheduleNotificationCursorIso(
        now.toIso8601String(),
      );
      return;
    }

    final merged = [...generated, ...existingItems];
    merged.sort((a, b) {
      final right =
          DateTime.tryParse(b.createdAtIso) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final left =
          DateTime.tryParse(a.createdAtIso) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });

    await _cacheService.saveScheduleNotificationHistoryMaps(
      merged.take(100).map((item) => item.toJson()).toList(growable: false),
    );
    await _cacheService.saveScheduleNotificationCursorIso(
      now.toIso8601String(),
    );
  }

  List<DateTime> _medicineOccurrencesBetween(
    CareSchedule schedule,
    DateTime start,
    DateTime end,
  ) {
    final occurrences = <DateTime>[];
    final startDate = DateTime(start.year, start.month, start.day);
    final endDate = DateTime(end.year, end.month, end.day);
    for (
      var day = startDate;
      !day.isAfter(endDate);
      day = day.add(const Duration(days: 1))
    ) {
      for (final rawTime in schedule.reminderTimes) {
        final parsed = _parseTime(rawTime);
        if (parsed == null) {
          continue;
        }
        final occurrence = DateTime(
          day.year,
          day.month,
          day.day,
          parsed.hour,
          parsed.minute,
        );
        if (!occurrence.isAfter(start) || occurrence.isAfter(end)) {
          continue;
        }
        occurrences.add(occurrence);
      }
    }
    return occurrences;
  }

  String _historyId(String scheduleId, DateTime occurrence) {
    return 'schedule-history-$scheduleId-${occurrence.toIso8601String()}';
  }

  String _formatHistoryTimeLabel(DateTime value) {
    final date =
        '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
    final time =
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    return '$date • $time';
  }

  String? _normalizePersonName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final segments = trimmed.split(RegExp(r'\s+'));
    return segments.map((segment) => _capitalizeSentence(segment)).join(' ');
  }

  String _capitalizeSentence(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}

class _HourMinute {
  const _HourMinute(this.hour, this.minute);

  final int hour;
  final int minute;
}
