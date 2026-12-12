import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../models/study_tools_models.dart';

class StudyToolsRepository {
  StudyToolsRepository(this._dio);

  final Dio _dio;

  Future<FlashcardDeck?> fetchFlashcards({
    required int courseId,
    required int lessonId,
  }) async {
    try {
      final response = await _dio
          .get<Map<String, dynamic>>('/api/flashcards/$courseId/$lessonId');
      final deckJson = response.data?['deck'];
      if (deckJson is Map<String, dynamic>) {
        return FlashcardDeck.fromJson(deckJson);
      }
      return null;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<FlashcardDeck> generateFlashcards({
    required int courseId,
    required int lessonId,
    required String transcript,
    int count = 5,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/flashcards',
        data: {
          'courseId': courseId,
          'lessonId': lessonId,
          'transcript': transcript.trim(),
          'count': count.clamp(5, 10),
        },
      );
      final deckJson = response.data?['deck'] as Map<String, dynamic>?;
      if (deckJson == null) {
        throw const ApiException(
          code: 'EMPTY_RESPONSE',
          message: 'Flashcard deck was not returned.',
        );
      }
      return FlashcardDeck.fromJson(deckJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<FlashcardDeck> setCardMastered({
    required String deckId,
    required String cardId,
    required bool mastered,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/api/flashcards/$deckId/cards/$cardId',
        data: {'mastered': mastered},
      );
      final deckJson = response.data?['deck'] as Map<String, dynamic>?;
      if (deckJson == null) {
        throw const ApiException(
          code: 'EMPTY_RESPONSE',
          message: 'Updated deck was not returned.',
        );
      }
      return FlashcardDeck.fromJson(deckJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CodeExplanationResult> explainCode({
    required String code,
    required String language,
    required String mode,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/ai/explain-code',
        data: {
          'code': code,
          'language': language,
          'mode': mode,
        },
        options: Options(receiveTimeout: const Duration(seconds: 65)),
      );
      return CodeExplanationResult.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<QuizQuestion>> generateLessonQuiz({
    required String lessonContent,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/ai/generate-quiz',
        data: {'lesson': lessonContent},
      );
      final raw = response.data?['questions'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(QuizQuestion.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final studyToolsRepositoryProvider = Provider<StudyToolsRepository>((ref) {
  return StudyToolsRepository(ref.watch(dioProvider));
});
