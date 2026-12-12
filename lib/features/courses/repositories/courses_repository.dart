import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_cache_service.dart';
import '../models/course_models.dart';

class CoursesRepository {
  CoursesRepository(this._dio, this._cache);

  final Dio _dio;
  final LocalCacheService _cache;

  static const String _catalogCacheKey = 'courses_catalog';
  static const String _myCoursesCacheKey = 'my_courses';

  Future<List<CourseSummary>> fetchCourses({
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/api/courses',
        queryParameters: {'page': page, 'limit': limit},
      );
      final raw = response.data ?? const [];
      final items = raw
          .whereType<Map<String, dynamic>>()
          .map(CourseSummary.fromJson)
          .toList();
      if (page == 1) {
        await _cache.saveJson(
          _catalogCacheKey,
          items.map((e) => e.toJson()).toList(),
        );
      }
      return items;
    } on DioException catch (e) {
      if (page == 1) {
        final cached = _cache.readJson(_catalogCacheKey);
        if (cached != null && cached.data is List) {
          return (cached.data as List)
              .whereType<Map<String, dynamic>>()
              .map(CourseSummary.fromJson)
              .toList();
        }
      }
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<CourseSummary>> fetchMyCourses() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/courses/my-courses');
      final raw = response.data ?? const [];
      final items = raw
          .whereType<Map<String, dynamic>>()
          .map(CourseSummary.fromJson)
          .toList();
      await _cache.saveJson(
        _myCoursesCacheKey,
        items.map((e) => e.toJson()).toList(),
      );
      return items;
    } on DioException catch (e) {
      final cached = _cache.readJson(_myCoursesCacheKey);
      if (cached != null && cached.data is List) {
        return (cached.data as List)
            .whereType<Map<String, dynamic>>()
            .map(CourseSummary.fromJson)
            .toList();
      }
      throw ApiException.fromDioException(e);
    }
  }

  Future<CourseSummary> fetchCourseById(int courseId) async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/courses/$courseId');
      return CourseSummary.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CourseLearningData> fetchCourseLearningData(int courseId) async {
    try {
      final response = await _dio
          .get<Map<String, dynamic>>('/api/courses/$courseId/learning');
      return CourseLearningData.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<CourseFeedbackItem>> fetchCourseFeedback(int courseId) async {
    try {
      final response =
          await _dio.get<dynamic>('/api/courses/$courseId/feedback');
      final body = response.data;
      final list = body is List
          ? body
          : (body is Map && body['feedbacks'] is List
              ? body['feedbacks'] as List
              : (body is Map && body['reviews'] is List
                  ? body['reviews'] as List
                  : const []));
      return list
          .whereType<Map<String, dynamic>>()
          .map(CourseFeedbackItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> submitCourseFeedback({
    required int courseId,
    required int rating,
    required String comment,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/api/courses/$courseId/feedback',
        data: {
          'rating': rating,
          'comment': comment.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteCourseFeedback(int courseId) async {
    try {
      await _dio.delete<dynamic>('/api/courses/$courseId/feedback');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> removeCourse(int courseId) async {
    try {
      await _dio.post<dynamic>(
        '/api/users/remove-course',
        data: {'courseId': courseId},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> purchaseFreeCourse({
    required int courseId,
    String? courseTitle,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/api/users/purchase-course',
        data: {
          'courseId': courseId,
          if (courseTitle != null) 'courseTitle': courseTitle,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<({String orderId, int amount, String currency, String paymentId})>
      createRazorpayOrder({
    required int courseId,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/payment/razorpay/create-order',
        data: {
          'courseId': courseId,
          'idempotencyKey': idempotencyKey,
        },
      );
      final data = response.data ?? const {};
      return (
        orderId: data['orderId']?.toString() ?? '',
        amount: (data['amount'] as num?)?.toInt() ?? 0,
        currency: data['currency']?.toString() ?? 'INR',
        paymentId: data['paymentId']?.toString() ?? '',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> verifyRazorpayPayment({
    required String orderId,
    required String paymentId,
    required String signature,
    required int courseId,
    String? courseTitle,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/api/payment/razorpay/verify',
        data: {
          'razorpay_order_id': orderId,
          'razorpay_payment_id': paymentId,
          'razorpay_signature': signature,
          'courseId': courseId,
          if (courseTitle != null && courseTitle.trim().isNotEmpty)
            'courseTitle': courseTitle.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<({String url, String paymentId})> createStripeCheckout({
    required int courseId,
    required String idempotencyKey,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/payment/create-checkout-session',
        data: {
          'courseId': courseId,
          'idempotencyKey': idempotencyKey,
        },
      );
      final data = response.data ?? const {};
      return (
        url: data['url']?.toString() ?? '',
        paymentId: data['paymentId']?.toString() ?? '',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> fetchPaymentStatus(String paymentId) async {
    try {
      final response = await _dio
          .get<Map<String, dynamic>>('/api/payment/status/$paymentId');
      return response.data?['status']?.toString() ?? 'pending';
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
