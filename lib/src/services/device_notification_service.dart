import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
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

class DeviceNotificationDiagnostics {
  const DeviceNotificationDiagnostics({
    required this.pushToken,
    required this.areNotificationsEnabled,
    required this.isPluginReady,
    required this.canUseExactAlarms,
    required this.isTokenRegisteredInProfile,
    required this.registeredTokenCount,
    required this.lastTokenSyncAtIso,
    required this.lastInitializationError,
  });

  final String? pushToken;
  final bool areNotificationsEnabled;
  final bool isPluginReady;
  final bool canUseExactAlarms;
  final bool isTokenRegisteredInProfile;
  final int registeredTokenCount;
  final String lastTokenSyncAtIso;
  final String? lastInitializationError;

  String get maskedPushToken {
    final token = pushToken?.trim() ?? '';
    if (token.isEmpty) {
      return 'Belum tersedia';
    }
    if (token.length <= 14) {
      return token;
    }
    return '${token.substring(0, 6)}...${token.substring(token.length - 6)}';
  }
}

class DeviceNotificationService {
  DeviceNotificationService._();

  static final DeviceNotificationService instance =
      DeviceNotificationService._();

  static const _medicineChannelId = 'medicine_schedule_channel';
  static const _checkupChannelId = 'checkup_schedule_channel';
  static const _remoteChannelId = 'remote_messages_channel';
  static const _defaultNotificationIcon = 'notification_icon';
  static const _largeNotificationIcon = DrawableResourceAndroidBitmap(
    'notification_large_icon',
  );
  static const _defaultTargetRoute = '/notifications';
  static const _payloadRouteKey = 'route';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final LocalCacheService _cacheService = LocalCacheService();
  bool _isInitialized = false;
  bool _isPluginReady = false;
  bool _canUseExactAlarms = false;
  bool _isRemoteMessagingConfigured = false;
  String? _lastInitializationError;
  GlobalKey<NavigatorState>? _navigatorKey;
  String? _pendingRouteName;
  StreamSubscription<String>? _tokenRefreshSubscription;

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
        onDidReceiveNotificationResponse: (response) {
          _openRouteFromPayload(response.payload);
        },
      );
      await _ensureAndroidChannels();
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _openRouteFromPayload(launchDetails?.notificationResponse?.payload);
      }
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
        final requestedNotifications = await android
            .requestNotificationsPermission();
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

  Future<DeviceNotificationPermissionStatus>
  requestDisplayPermissionsIfNeeded() async {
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
      if (androidEnabled == true) {
        return DeviceNotificationPermissionStatus.granted;
      }
      final requestedNotifications = await android
          .requestNotificationsPermission();
      if (requestedNotifications != true) {
        return DeviceNotificationPermissionStatus.denied;
      }
      final enabledAfterRequest = await android.areNotificationsEnabled();
      return enabledAfterRequest == true
          ? DeviceNotificationPermissionStatus.granted
          : DeviceNotificationPermissionStatus.denied;
    }

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional
        ? DeviceNotificationPermissionStatus.granted
        : DeviceNotificationPermissionStatus.denied;
  }

  String? get lastInitializationError => _lastInitializationError;

  void attachNavigator(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    _flushPendingRoute();
  }

  Future<void> initializeRemoteMessaging() async {
    if (_isRemoteMessagingConfigured) {
      return;
    }
    await initialize();
    FirebaseMessaging.onMessage.listen(_handleForegroundRemoteMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessageOpened);
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleRemoteMessageOpened(initialMessage);
    }
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    _isRemoteMessagingConfigured = true;
  }

  Future<String?> getDevicePushToken() async {
    try {
      return await _messaging.getToken();
    } catch (error, stackTrace) {
      debugPrint('DeviceNotificationService.getDevicePushToken failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  Future<DeviceNotificationDiagnostics> loadDiagnostics({
    required AppUser? user,
  }) async {
    await initialize();
    final token = await getDevicePushToken();
    final normalizedToken = token?.trim() ?? '';
    final registeredTokens =
        user?.devicePushTokens
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toSet() ??
        const <String>{};
    return DeviceNotificationDiagnostics(
      pushToken: normalizedToken.isEmpty ? null : normalizedToken,
      areNotificationsEnabled: await _areDisplayNotificationsEnabled(),
      isPluginReady: _isPluginReady,
      canUseExactAlarms: _canUseExactAlarms,
      isTokenRegisteredInProfile:
          normalizedToken.isNotEmpty &&
          registeredTokens.contains(normalizedToken),
      registeredTokenCount: registeredTokens.length,
      lastTokenSyncAtIso: user?.devicePushTokenUpdatedAtIso ?? '',
      lastInitializationError: _lastInitializationError,
    );
  }

  Future<void> bindPushTokenRefreshHandler(
    Future<void> Function(String token) onTokenRefresh,
  ) async {
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((token) async {
      if (token.trim().isEmpty) {
        return;
      }
      try {
        await onTokenRefresh(token);
      } catch (error, stackTrace) {
        debugPrint(
          'DeviceNotificationService.bindPushTokenRefreshHandler failed: $error',
        );
        debugPrintStack(stackTrace: stackTrace);
      }
    });
  }

  Future<void> handleBackgroundRemoteMessage(RemoteMessage message) async {
    await initialize();
    if (!_isPluginReady || message.notification != null) {
      return;
    }
    final title = _remoteTitleFor(message);
    final body = _remoteBodyFor(message);
    if (title.isEmpty && body.isEmpty) {
      return;
    }
    await _plugin.show(
      id: _stableId(
        'remote-${message.messageId ?? DateTime.now().toIso8601String()}',
      ),
      title: title,
      body: body,
      notificationDetails: _buildRemoteNotificationDetails(body),
      payload: _notificationPayload(routeName: _routeFromData(message.data)),
    );
  }

  Future<List<ReminderItem>> loadMergedInAppNotifications({
    required AppUser? user,
    required List<ReminderItem> tipReminders,
  }) async {
    await refreshInAppNotificationHistory(user);
    final dismissedIds = (await _cacheService.getDismissedReminderIds())
        .toSet();
    final scheduleItems =
        (await _cacheService.getScheduleNotificationHistoryMaps())
            .map(ReminderItem.fromJson)
            .toList(growable: false);
    final merged = <ReminderItem>[...scheduleItems, ...tipReminders];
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

  Future<void> _ensureAndroidChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      return;
    }
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _remoteChannelId,
        'Pesan aplikasi',
        description: 'Notifikasi penting dari aplikasi',
        importance: Importance.max,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _medicineChannelId,
        'Jadwal obat anak',
        description: 'Pengingat konsumsi obat anak',
        importance: Importance.max,
      ),
    );
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _checkupChannelId,
        'Jadwal kontrol dokter',
        description: 'Pengingat jadwal kontrol dokter anak',
        importance: Importance.max,
      ),
    );
  }

  Future<bool> _areDisplayNotificationsEnabled() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() == true;
    }

    final settings = await _messaging.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<void> _handleForegroundRemoteMessage(RemoteMessage message) async {
    final title = _remoteTitleFor(message);
    final body = _remoteBodyFor(message);
    if (title.isEmpty && body.isEmpty) {
      return;
    }
    final typeKey = _typeKeyFromData(message.data);
    await _plugin.show(
      id: _stableId(
        'foreground-remote-${message.messageId ?? DateTime.now().toIso8601String()}',
      ),
      title: title,
      body: body,
      notificationDetails: _notificationDetailsForType(
        typeKey: typeKey,
        body: body,
      ),
      payload: _notificationPayload(routeName: _routeFromData(message.data)),
    );
  }

  Future<DeviceNotificationPermissionStatus> sendTestLocalNotification() async {
    final permissionStatus = await requestPermissionsIfNeeded();
    if (permissionStatus == DeviceNotificationPermissionStatus.denied ||
        permissionStatus == DeviceNotificationPermissionStatus.unavailable) {
      return permissionStatus;
    }
    final now = DateTime.now();
    final body =
        'Notifikasi uji ini dikirim dari perangkat pada ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}.';
    await _plugin.show(
      id: _stableId('local-test-${now.toIso8601String()}'),
      title: 'Uji pengingat perangkat',
      body: body,
      notificationDetails: _notificationDetailsForType(
        typeKey: CareScheduleTypeCatalog.medicine,
        body: body,
      ),
      payload: _notificationPayload(),
    );
    return permissionStatus;
  }

  void _handleRemoteMessageOpened(RemoteMessage message) {
    _openRoute(_routeFromData(message.data));
  }

  NotificationDetails _notificationDetailsForType({
    required String typeKey,
    required String body,
  }) {
    final channelId = switch (typeKey) {
      CareScheduleTypeCatalog.medicine => _medicineChannelId,
      CareScheduleTypeCatalog.checkup => _checkupChannelId,
      _ => _remoteChannelId,
    };
    final channelName = switch (typeKey) {
      CareScheduleTypeCatalog.medicine => 'Jadwal obat anak',
      CareScheduleTypeCatalog.checkup => 'Jadwal kontrol dokter',
      _ => 'Pesan aplikasi',
    };
    final channelDescription = switch (typeKey) {
      CareScheduleTypeCatalog.medicine => 'Pengingat konsumsi obat anak',
      CareScheduleTypeCatalog.checkup => 'Pengingat jadwal kontrol dokter anak',
      _ => 'Notifikasi penting dari aplikasi',
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        icon: _defaultNotificationIcon,
        importance: Importance.max,
        priority: Priority.high,
        largeIcon: _largeNotificationIcon,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  NotificationDetails _buildRemoteNotificationDetails(String body) {
    return _notificationDetailsForType(typeKey: 'remote', body: body);
  }

  String _remoteTitleFor(RemoteMessage message) {
    final notification = message.notification;
    if ((notification?.title ?? '').trim().isNotEmpty) {
      return notification!.title!.trim();
    }
    final dataTitle = message.data['title']?.toString().trim() ?? '';
    if (dataTitle.isNotEmpty) {
      return dataTitle;
    }
    return 'Notifikasi aplikasi';
  }

  String _remoteBodyFor(RemoteMessage message) {
    final notification = message.notification;
    if ((notification?.body ?? '').trim().isNotEmpty) {
      return notification!.body!.trim();
    }
    return message.data['body']?.toString().trim() ?? '';
  }

  String _typeKeyFromData(Map<String, dynamic> data) {
    final raw = data['typeKey']?.toString().trim() ?? '';
    if (CareScheduleTypeCatalog.values.contains(raw)) {
      return raw;
    }
    return 'remote';
  }

  String _routeFromData(Map<String, dynamic> data) {
    final route = data[_payloadRouteKey]?.toString().trim() ?? '';
    return route.isEmpty ? _defaultTargetRoute : route;
  }

  String _notificationPayload({String routeName = _defaultTargetRoute}) {
    return jsonEncode({_payloadRouteKey: routeName});
  }

  void _openRouteFromPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) {
      _openRoute(_defaultTargetRoute);
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        _openRoute(_routeFromData(decoded));
        return;
      }
    } catch (_) {}
    _openRoute(_defaultTargetRoute);
  }

  void _openRoute(String routeName) {
    final navigatorState = _navigatorKey?.currentState;
    if (navigatorState == null) {
      _pendingRouteName = routeName;
      return;
    }
    navigatorState.pushNamed(routeName);
  }

  void _flushPendingRoute() {
    final routeName = _pendingRouteName;
    if (routeName == null) {
      return;
    }
    final navigatorState = _navigatorKey?.currentState;
    if (navigatorState == null) {
      return;
    }
    _pendingRouteName = null;
    navigatorState.pushNamed(routeName);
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
        notificationDetails: _notificationDetailsForType(
          typeKey: CareScheduleTypeCatalog.checkup,
          body: body,
        ),
        payload: _notificationPayload(),
        androidScheduleMode: _androidScheduleMode,
      );
      return;
    }

    if (schedule.repeatStartDate != null && schedule.repeatEndDate != null) {
      await _scheduleFiniteMedicineEntries(
        schedule: schedule,
        childName: childName,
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
        notificationDetails: _notificationDetailsForType(
          typeKey: CareScheduleTypeCatalog.medicine,
          body: body,
        ),
        payload: _notificationPayload(),
        androidScheduleMode: _androidScheduleMode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> _scheduleFiniteMedicineEntries({
    required CareSchedule schedule,
    required String? childName,
  }) async {
    final now = DateTime.now();
    final occurrences = _medicineOccurrencesBetween(
      schedule,
      now.subtract(const Duration(seconds: 1)),
      _endOfDay(schedule.repeatEndDate!),
    );
    for (var index = 0; index < occurrences.length; index++) {
      final occurrence = occurrences[index];
      if (!occurrence.isAfter(now)) {
        continue;
      }
      final body = _buildMedicineBody(schedule, childName);
      await _plugin.zonedSchedule(
        id: _stableId(
          '${schedule.id}-medicine-${occurrence.toIso8601String()}-$index',
        ),
        title: _buildMedicineTitle(schedule, childName),
        body: body,
        scheduledDate: tz.TZDateTime.from(occurrence, tz.local),
        notificationDetails: _notificationDetailsForType(
          typeKey: CareScheduleTypeCatalog.medicine,
          body: body,
        ),
        payload: _notificationPayload(),
        androidScheduleMode: _androidScheduleMode,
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
    final repeatStartDate = schedule.repeatStartDate;
    final repeatEndDate = schedule.repeatEndDate;
    var startDate = _normalizeDate(start);
    var endDate = _normalizeDate(end);
    if (repeatStartDate != null) {
      final normalizedRepeatStart = _normalizeDate(repeatStartDate);
      if (startDate.isBefore(normalizedRepeatStart)) {
        startDate = normalizedRepeatStart;
      }
    }
    if (repeatEndDate != null) {
      final normalizedRepeatEnd = _normalizeDate(repeatEndDate);
      if (endDate.isAfter(normalizedRepeatEnd)) {
        endDate = normalizedRepeatEnd;
      }
    }
    if (endDate.isBefore(startDate)) {
      return occurrences;
    }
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

  DateTime _normalizeDate(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  DateTime _endOfDay(DateTime value) {
    return DateTime(value.year, value.month, value.day, 23, 59, 59, 999);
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
