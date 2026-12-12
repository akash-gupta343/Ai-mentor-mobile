import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../features/notifications/models/notification_model.dart';
import '../storage/local_cache_service.dart';

class SystemNotificationService {
  SystemNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static VoidCallback? _onTapCallback;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    'ai_mentor_alerts',
    'AI Mentor Notifications',
    description: 'Course updates, security alerts, and discussion replies.',
    importance: Importance.high,
  );

  static Future<void> initialize({VoidCallback? onNotificationTap}) async {
    _onTapCallback = onNotificationTap;
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: (_) {
          _onTapCallback?.call();
        },
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(_androidChannel);

      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  static Future<void> requestPermissions() async {
    if (!_initialized || kIsWeb) return;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();

      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}
  }

  static Future<void> surfaceUnreadNotifications({
    required List<NotificationItem> items,
    required LocalCacheService cache,
  }) async {
    if (!_initialized || kIsWeb || items.isEmpty) return;

    final alreadySurfaced = cache.getSurfacedNotificationIds().toSet();
    final updatedIds = <String>[...alreadySurfaced];
    var changed = false;

    for (final item in items.where((n) => n.unread)) {
      if (item.id.isEmpty || alreadySurfaced.contains(item.id)) continue;

      final notificationId = _stableIntId(item.id);
      try {
        await _plugin.show(
          notificationId,
          item.title,
          item.message,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _androidChannel.id,
              _androidChannel.name,
              channelDescription: _androidChannel.description,
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
        );
        updatedIds.insert(0, item.id);
        changed = true;
      } catch (_) {}
    }

    if (changed) {
      await cache.setSurfacedNotificationIds(updatedIds);
    }
  }

  static int _stableIntId(String rawId) {
    var hash = 0;
    for (final code in rawId.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
