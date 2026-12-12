import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/services/system_notification_service.dart';
import '../../../core/storage/local_cache_service.dart';
import '../models/notification_model.dart';

class NotificationsRepository {
  NotificationsRepository(this._dio);

  final Dio _dio;

  Future<int> fetchUnreadCount() async {
    try {
      final response = await _dio
          .get<Map<String, dynamic>>('/api/notifications/unread-count');
      return (response.data?['count'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<NotificationItem>> fetchNotifications() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/notifications');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(NotificationItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> markRead(String id) async {
    try {
      await _dio.patch<dynamic>('/api/notifications/$id/read');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _dio.patch<dynamic>('/api/notifications/read-all');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> clearAll() async {
    try {
      await _dio.delete<dynamic>('/api/notifications/clear');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(dioProvider));
});

Future<void> syncUnreadToSystemTray({
  required NotificationsRepository repo,
  required LocalCacheService cache,
}) async {
  try {
    final items = await repo.fetchNotifications();
    await SystemNotificationService.surfaceUnreadNotifications(
      items: items,
      cache: cache,
    );
  } catch (_) {}
}

final unreadNotificationsCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(notificationsRepositoryProvider);
  final count = await repo.fetchUnreadCount();
  if (count > 0) {
    unawaited(
      syncUnreadToSystemTray(
        repo: repo,
        cache: ref.read(localCacheServiceProvider),
      ),
    );
  }
  return count;
});

final notificationsListProvider =
    FutureProvider.autoDispose<List<NotificationItem>>((ref) async {
  final repo = ref.watch(notificationsRepositoryProvider);
  final items = await repo.fetchNotifications();
  unawaited(
    SystemNotificationService.surfaceUnreadNotifications(
      items: items,
      cache: ref.read(localCacheServiceProvider),
    ),
  );
  return items;
});
