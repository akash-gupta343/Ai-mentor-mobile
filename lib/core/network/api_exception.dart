import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.retryAfterSeconds,
    this.requiresEnrollment = false,
  });

  final String code;
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
  final int? retryAfterSeconds;
  final bool requiresEnrollment;

  bool get isUnauthorized => statusCode == 401;
  bool get isRateLimited => statusCode == 429;
  bool get isNetworkError =>
      code == 'NETWORK_ERROR' || code == 'CONNECTION_TIMEOUT';

  @override
  String toString() => message;

  static ApiException fromDioException(DioException error) {
    if (error.error is ApiException) {
      return error.error as ApiException;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          code: 'CONNECTION_TIMEOUT',
          message: 'Request timed out. Please check your connection and try again.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          code: 'NETWORK_ERROR',
          message: 'Unable to reach the server. Check your internet connection.',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          code: 'REQUEST_CANCELLED',
          message: 'Request was cancelled.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          code: 'BAD_CERTIFICATE',
          message: 'Secure connection could not be verified.',
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
      default:
        return fromResponse(error.response);
    }
  }

  static ApiException fromResponse(Response<dynamic>? response) {
    if (response == null) {
      return const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Network error occurred. Please try again.',
      );
    }

    final statusCode = response.statusCode;
    final data = response.data;
    final serverHeader =
        response.headers.value('server')?.toLowerCase() ?? '';

    if (statusCode == 403 && serverHeader.contains('airtunes')) {
      return const ApiException(
        code: 'WRONG_SERVER_PORT_5000',
        statusCode: 403,
        message:
            'macOS AirPlay Receiver answered on port 5000 instead of the AI Mentor backend. '
            'Disable AirPlay Receiver or run the backend on another port with --dart-define=API_BASE_URL=http://10.0.2.2:<PORT>.',
      );
    }

    int? retryAfter = _parseRetryAfterHeader(response.headers.value('retry-after'));
    String code = _defaultCodeForStatus(statusCode);
    String message = _defaultMessageForStatus(statusCode);
    final fieldErrors = <String, String>{};
    bool requiresEnrollment = false;

    if (data is Map) {
      requiresEnrollment = data['requiresEnrollment'] == true;
      final bodyRetry = data['retryAfter'];
      if (retryAfter == null && bodyRetry is num) {
        retryAfter = bodyRetry.ceil();
      }

      final nestedError = data['error'];
      if (nestedError is Map) {
        if (nestedError['code'] is String &&
            (nestedError['code'] as String).isNotEmpty) {
          code = nestedError['code'] as String;
        }
        if (nestedError['message'] is String &&
            (nestedError['message'] as String).isNotEmpty) {
          message = nestedError['message'] as String;
        }
        final details = nestedError['details'];
        if (details is List) {
          for (final item in details) {
            if (item is Map) {
              final field = (item['field'] ?? item['path'])?.toString();
              final detailMsg = item['message']?.toString();
              if (field != null &&
                  field.isNotEmpty &&
                  detailMsg != null &&
                  detailMsg.isNotEmpty) {
                fieldErrors[field] = detailMsg;
              }
            }
          }
        }
      } else {
        final topMessage = data['message']?.toString();
        final topError = nestedError?.toString();
        if (topMessage != null && topMessage.isNotEmpty) {
          message = topMessage;
        } else if (topError != null && topError.isNotEmpty) {
          message = topError;
        }
      }
    } else if (data is String && data.trim().isNotEmpty) {
      message = data.trim();
    }

    return ApiException(
      code: code,
      message: message,
      statusCode: statusCode,
      fieldErrors: fieldErrors,
      retryAfterSeconds: retryAfter,
      requiresEnrollment: requiresEnrollment,
    );
  }

  static int? _parseRetryAfterHeader(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final seconds = int.tryParse(raw.trim());
    if (seconds != null && seconds >= 0) return seconds;
    return null;
  }

  static String _defaultCodeForStatus(int? status) {
    switch (status) {
      case 400:
        return 'BAD_REQUEST';
      case 401:
        return 'UNAUTHORIZED';
      case 403:
        return 'FORBIDDEN';
      case 404:
        return 'NOT_FOUND';
      case 409:
        return 'CONFLICT';
      case 413:
        return 'PAYLOAD_TOO_LARGE';
      case 422:
        return 'VALIDATION_ERROR';
      case 429:
        return 'RATE_LIMITED';
      default:
        return (status != null && status >= 500)
            ? 'INTERNAL_SERVER_ERROR'
            : 'UNKNOWN_ERROR';
    }
  }

  static String _defaultMessageForStatus(int? status) {
    switch (status) {
      case 400:
        return 'Please check your input and try again.';
      case 401:
        return 'Your session has expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'This resource conflicts with existing data.';
      case 413:
        return 'The uploaded file or request exceeds the size limit.';
      case 429:
        return 'Too many requests. Please wait before trying again.';
      default:
        return (status != null && status >= 500)
            ? 'Server error occurred. Please try again shortly.'
            : 'Something went wrong. Please try again.';
    }
  }
}
