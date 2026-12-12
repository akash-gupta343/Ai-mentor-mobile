import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../models/progress_models.dart';
import '../repositories/progress_repository.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(
    ref.watch(dioProvider),
    ref.watch(localCacheServiceProvider),
  );
});

final analyticsProvider =
    FutureProvider.autoDispose<AnalyticsSummary>((ref) {
  return ref.watch(progressRepositoryProvider).fetchAnalytics();
});

final calendarTasksProvider =
    FutureProvider.autoDispose<List<CalendarTaskModel>>((ref) {
  return ref.watch(progressRepositoryProvider).fetchCalendarTasks();
});

final certificatesProvider =
    FutureProvider.autoDispose<CertificatesOverview>((ref) {
  return ref.watch(progressRepositoryProvider).fetchCertificates();
});

final watchedVideosProvider =
    FutureProvider.autoDispose<WatchedVideosResponse>((ref) {
  return ref.watch(progressRepositoryProvider).fetchWatchedVideos();
});
