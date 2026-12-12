import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../models/community_models.dart';
import '../repositories/community_repository.dart';

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository(ref.watch(dioProvider));
});

final globalPostsProvider = FutureProvider.autoDispose
    .family<List<CommunityPost>, ({String category, String sort})>((ref, args) {
  return ref
      .watch(communityRepositoryProvider)
      .fetchGlobalPosts(category: args.category, sort: args.sort);
});

final courseRoomsProvider =
    FutureProvider.autoDispose<List<CourseRoomStat>>((ref) {
  return ref.watch(communityRepositoryProvider).fetchCourseRooms();
});

final coursePostsProvider = FutureProvider.autoDispose
    .family<List<CommunityPost>, ({int courseId, String sort})>((ref, args) {
  return ref
      .watch(communityRepositoryProvider)
      .fetchCoursePosts(courseId: args.courseId, sort: args.sort);
});
