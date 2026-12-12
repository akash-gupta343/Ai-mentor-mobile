import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../models/community_models.dart';

class CommunityRepository {
  CommunityRepository(this._dio);

  final Dio _dio;

  Future<List<CommunityPost>> fetchGlobalPosts({
    String? category,
    String sort = 'latest',
    int page = 1,
    int limit = 25,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/api/community/global',
        queryParameters: {
          if (category != null && category != 'All Categories')
            'category': category,
          'sort': sort,
          'page': page,
          'limit': limit,
        },
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CommunityPost.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<CourseRoomStat>> fetchCourseRooms() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/community/courses');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CourseRoomStat.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<CommunityPost>> fetchCoursePosts({
    required int courseId,
    String sort = 'latest',
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/api/community/course/$courseId',
        queryParameters: {'sort': sort, 'page': 1, 'limit': 25},
      );
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(CommunityPost.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CommunityPost> createPost({
    required String type,
    required String content,
    String? category,
    int? courseId,
    String? courseName,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/community',
        data: {
          'type': type,
          'content': content.trim(),
          if (type == 'global') 'category': category ?? 'General',
          if (type == 'course') ...{
            'courseId': courseId,
            'courseName': courseName,
          },
        },
      );
      return CommunityPost.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CommunityPost> editPost({
    required String postId,
    required String content,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/api/community/$postId',
        data: {'content': content.trim()},
      );
      return CommunityPost.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _dio.delete<dynamic>('/api/community/$postId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CommunityPost> toggleLike(String postId) async {
    try {
      final response =
          await _dio.put<Map<String, dynamic>>('/api/community/$postId/like');
      return CommunityPost.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CommunityPost> toggleDislike(String postId) async {
    try {
      final response = await _dio
          .put<Map<String, dynamic>>('/api/community/$postId/dislike');
      return CommunityPost.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CommunityPost> addReply({
    required String postId,
    required String text,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/community/$postId/reply',
        data: {'text': text.trim()},
      );
      return CommunityPost.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CommunityPost> editReply({
    required String postId,
    required String replyId,
    required String text,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/api/community/$postId/reply/$replyId',
        data: {'text': text.trim()},
      );
      return CommunityPost.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteReply({
    required String postId,
    required String replyId,
  }) async {
    try {
      await _dio.delete<dynamic>('/api/community/$postId/reply/$replyId');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> reportContent({
    required String postId,
    String? replyId,
    required String reason,
    String? description,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/api/community/$postId/report',
        data: {
          if (replyId != null && replyId.isNotEmpty) 'replyId': replyId,
          'reason': reason.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
