import 'package:dio/dio.dart';

import '../storage/secure_storage_service.dart';
import 'api_exception.dart';

typedef UnauthorizedCallback = Future<void> Function();

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required UnauthorizedCallback onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _onUnauthorized = onUnauthorized;

  final TokenStorage _tokenStorage;
  final UnauthorizedCallback _onUnauthorized;

  static bool isPublicAuthRoute(String path) {
    return path.startsWith('/api/auth/') || path.startsWith('/health/');
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!isPublicAuthRoute(options.path) &&
        !options.headers.containsKey('Authorization')) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;

    if (statusCode == 401 && !isPublicAuthRoute(path)) {
      final requestHeader = err.requestOptions.headers['Authorization']?.toString();
      final requestToken = requestHeader != null && requestHeader.startsWith('Bearer ')
          ? requestHeader.substring(7)
          : null;
      final activeToken = await _tokenStorage.readToken();

      if (activeToken != null &&
          requestToken != null &&
          activeToken == requestToken) {
        await _onUnauthorized();
      }
    }

    final normalized = ApiException.fromDioException(err);
    handler.next(
      err.copyWith(
        error: normalized,
        message: normalized.message,
      ),
    );
  }
}
