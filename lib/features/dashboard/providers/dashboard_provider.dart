import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../courses/models/course_models.dart';
import '../../courses/providers/courses_provider.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../progress/models/progress_models.dart';
import '../../progress/providers/progress_provider.dart';

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.catalog,
    required this.myCourses,
    required this.analytics,
    required this.certificates,
    required this.tasks,
    required this.totalCoursesCount,
  });

  final List<CourseSummary> catalog;
  final List<CourseSummary> myCourses;
  final AnalyticsSummary analytics;
  final CertificatesOverview certificates;
  final List<CalendarTaskModel> tasks;
  final int totalCoursesCount;
}

final dashboardProvider =
    FutureProvider.autoDispose<DashboardSnapshot>((ref) async {
  final dio = ref.watch(dioProvider);
  final coursesRepo = ref.watch(coursesRepositoryProvider);
  final progressRepo = ref.watch(progressRepositoryProvider);

  Future<T> safeCall<T>(Future<T> future, T fallback) async {
    try {
      return await future;
    } catch (_) {
      return fallback;
    }
  }

  final catalogFuture = safeCall(coursesRepo.fetchCourses(limit: 20), <CourseSummary>[]);
  final myCoursesFuture = safeCall(coursesRepo.fetchMyCourses(), <CourseSummary>[]);
  final analyticsFuture = safeCall(progressRepo.fetchAnalytics(), AnalyticsSummary.empty);
  final certsFuture = safeCall(progressRepo.fetchCertificates(), CertificatesOverview.empty);
  final tasksFuture = safeCall(progressRepo.fetchCalendarTasks(), <CalendarTaskModel>[]);
  final cardsFuture = safeCall<int>(
    dio.get<Map<String, dynamic>>('/api/courses/stats/cards').then(
          (res) => (res.data?['totalCourses'] as num?)?.toInt() ?? 0,
        ),
    0,
  );

  ref.invalidate(unreadNotificationsCountProvider);

  final results = await Future.wait<dynamic>([
    catalogFuture,
    myCoursesFuture,
    analyticsFuture,
    certsFuture,
    tasksFuture,
    cardsFuture,
  ]);

  final catalog = results[0] as List<CourseSummary>;
  final totalCards = results[5] as int;

  return DashboardSnapshot(
    catalog: catalog,
    myCourses: results[1] as List<CourseSummary>,
    analytics: results[2] as AnalyticsSummary,
    certificates: results[3] as CertificatesOverview,
    tasks: results[4] as List<CalendarTaskModel>,
    totalCoursesCount: totalCards > 0 ? totalCards : catalog.length,
  );
});
