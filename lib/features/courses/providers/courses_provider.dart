import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../models/course_models.dart';
import '../repositories/courses_repository.dart';

final coursesRepositoryProvider = Provider<CoursesRepository>((ref) {
  return CoursesRepository(
    ref.watch(dioProvider),
    ref.watch(localCacheServiceProvider),
  );
});

final coursesCatalogProvider =
    FutureProvider.autoDispose<List<CourseSummary>>((ref) {
  return ref.watch(coursesRepositoryProvider).fetchCourses();
});

final myCoursesProvider =
    FutureProvider.autoDispose<List<CourseSummary>>((ref) {
  return ref.watch(coursesRepositoryProvider).fetchMyCourses();
});

final courseDetailProvider =
    FutureProvider.autoDispose.family<CourseSummary, int>((ref, courseId) {
  return ref.watch(coursesRepositoryProvider).fetchCourseById(courseId);
});

final courseLearningDataProvider =
    FutureProvider.autoDispose.family<CourseLearningData, int>((ref, courseId) {
  return ref.watch(coursesRepositoryProvider).fetchCourseLearningData(courseId);
});

final courseFeedbackProvider =
    FutureProvider.autoDispose.family<List<CourseFeedbackItem>, int>(
  (ref, courseId) {
    return ref.watch(coursesRepositoryProvider).fetchCourseFeedback(courseId);
  },
);
