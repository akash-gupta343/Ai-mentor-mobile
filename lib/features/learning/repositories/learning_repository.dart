import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/storage/local_cache_service.dart';
import '../models/learning_models.dart';

class LearningRepository {
  LearningRepository(this._dio, this._cache);

  final Dio _dio;
  final LocalCacheService _cache;

  Future<List<VoiceOption>> fetchVoices() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/ai/voices');
      final raw = response.data?['voices'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(VoiceOption.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AiVideoJobResponse> generateAiVideo({
    required int courseId,
    required int lessonId,
    required String celebrity,
    String? voiceId,
    String? speechRate,
    String? speechPitch,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/ai/generate-video',
        data: {
          'courseId': courseId,
          'lessonId': lessonId,
          'celebrity': celebrity,
          if (voiceId != null && voiceId.isNotEmpty) 'voice_id': voiceId,
          if (speechRate != null && speechRate.isNotEmpty)
            'speech_rate': speechRate,
          if (speechPitch != null && speechPitch.isNotEmpty)
            'speech_pitch': speechPitch,
        },
      );
      return AiVideoJobResponse.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AiVideoJobResponse> pollJobStatus(String jobId) async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/ai/status/$jobId');
      return AiVideoJobResponse.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> fetchTranscript(String filename) async {
    final cacheKey = 'transcript_$filename';
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/ai/transcript/${Uri.encodeComponent(filename)}',
      );
      final content = response.data?['content']?.toString() ?? '';
      if (content.isNotEmpty) {
        await _cache.saveJson(cacheKey, {'content': content});
      }
      return content;
    } on DioException catch (e) {
      final cached = _cache.readJson(cacheKey);
      if (cached != null && cached.data is Map<String, dynamic>) {
        final content =
            (cached.data as Map<String, dynamic>)['content']?.toString();
        if (content != null && content.isNotEmpty) return content;
      }
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> syncCourseProgress({
    required int courseId,
    Map<String, dynamic>? currentLesson,
    Map<String, dynamic>? completedLesson,
    Map<String, dynamic>? lessonData,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/users/course-progress',
        data: {
          'courseId': courseId,
          if (currentLesson != null) 'currentLesson': currentLesson,
          if (completedLesson != null) 'completedLesson': completedLesson,
          if (lessonData != null) 'lessonData': lessonData,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final learningRepositoryProvider = Provider<LearningRepository>((ref) {
  return LearningRepository(
    ref.watch(dioProvider),
    ref.watch(localCacheServiceProvider),
  );
});

final aiVoicesProvider = FutureProvider.autoDispose<List<VoiceOption>>((ref) {
  return ref.watch(learningRepositoryProvider).fetchVoices();
});
