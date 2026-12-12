import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../models/mentor_models.dart';
import '../utils/chat_history_formatter.dart';

class MentorReply {
  const MentorReply({
    required this.reply,
    this.route,
    this.lessonId,
    this.errorCategory,
  });

  final String reply;
  final String? route;
  final int? lessonId;
  final String? errorCategory;
}

class MentorRepository {
  MentorRepository(this._dio);

  final Dio _dio;

  Future<MentorContextSummary> fetchContext() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/assistant/context');
      return MentorContextSummary.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<MentorReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
  }) async {
    final normalizedHistory = ChatHistoryFormatter.normalize(history);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/assistant/chat',
        data: {
          'message': message.trim(),
          'history': normalizedHistory.map((e) => e.toJson()).toList(),
        },
      );
      final data = response.data ?? const <String, dynamic>{};
      final rawLessonId = data['lessonId'];
      final lessonId = rawLessonId is num
          ? rawLessonId.toInt()
          : int.tryParse(rawLessonId?.toString() ?? '');
      return MentorReply(
        reply: data['reply']?.toString() ??
            'I could not generate a response. Please try again.',
        route: data['route']?.toString(),
        lessonId: lessonId,
        errorCategory: data['error']?.toString(),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
