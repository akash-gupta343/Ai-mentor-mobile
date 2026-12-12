import 'package:ai_mentor/core/network/api_exception.dart';
import 'package:ai_mentor/core/network/auth_interceptor.dart';
import 'package:ai_mentor/core/storage/secure_storage_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage(this.token);

  String? token;

  @override
  Future<void> clearAll() async => token = null;

  @override
  Future<String?> readAuthProvider() async => 'email';

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeAuthProvider(String provider) async {}

  @override
  Future<void> writeToken(String value) async => token = value;
}

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }
}

void main() {
  group('ApiException.fromResponse', () {
    test('normalizes primary envelope with field details', () {
      final response = Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/auth/register'),
        statusCode: 400,
        data: {
          'success': false,
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'Validation failed',
            'details': [
              {'field': 'email', 'message': 'Invalid email'},
            ],
          },
        },
      );

      final ex = ApiException.fromResponse(response);
      expect(ex.code, 'VALIDATION_ERROR');
      expect(ex.message, 'Validation failed');
      expect(ex.statusCode, 400);
      expect(ex.fieldErrors['email'], 'Invalid email');
    });

    test('parses 429 Retry-After header and requiresEnrollment flag', () {
      final response = Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/assistant/chat'),
        statusCode: 429,
        headers: Headers.fromMap({
          'retry-after': ['45'],
        }),
        data: {
          'message': 'Too many chat requests',
          'requiresEnrollment': true,
        },
      );

      final ex = ApiException.fromResponse(response);
      expect(ex.isRateLimited, isTrue);
      expect(ex.retryAfterSeconds, 45);
      expect(ex.requiresEnrollment, isTrue);
      expect(ex.message, 'Too many chat requests');
    });

    test('surfaces clear diagnostic when macOS AirTunes responds 403 on port 5000',
        () {
      final response = Response<dynamic>(
        requestOptions: RequestOptions(path: '/api/auth/register'),
        statusCode: 403,
        headers: Headers.fromMap({
          'server': ['AirTunes/860.7.1'],
        }),
        data: '',
      );

      final ex = ApiException.fromResponse(response);
      expect(ex.code, 'WRONG_SERVER_PORT_5000');
      expect(ex.message, contains('AirPlay Receiver'));
    });
  });

  group('AuthInterceptor', () {
    test('injects Bearer header on protected routes and skips /api/auth/', () async {
      final storage = _FakeTokenStorage('jwt-123');
      String? protectedHeader;
      String? authHeader;

      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
      dio.httpClientAdapter = _TestAdapter((options) {
        if (options.path.startsWith('/api/auth/')) {
          authHeader = options.headers['Authorization']?.toString();
        } else {
          protectedHeader = options.headers['Authorization']?.toString();
        }
        return ResponseBody.fromString('{}', 200);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: storage,
          onUnauthorized: () async {},
        ),
      );

      await dio.post<dynamic>('/api/auth/login');
      await dio.get<dynamic>('/api/courses/my-courses');

      expect(authHeader, isNull);
      expect(protectedHeader, 'Bearer jwt-123');
    });

    test('calls onUnauthorized only when 401 token matches active stored token',
        () async {
      final storage = _FakeTokenStorage('active-token');
      var unauthorizedCalls = 0;

      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
      dio.httpClientAdapter = _TestAdapter(
        (_) => ResponseBody.fromString('{"message":"Unauthorized"}', 401),
      );
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: storage,
          onUnauthorized: () async => unauthorizedCalls++,
        ),
      );

      await expectLater(
        () => dio.get<dynamic>(
          '/api/users/profile',
          options: Options(headers: {'Authorization': 'Bearer stale-token'}),
        ),
        throwsA(isA<DioException>()),
      );
      expect(unauthorizedCalls, 0);

      await expectLater(
        () => dio.get<dynamic>('/api/users/profile'),
        throwsA(isA<DioException>()),
      );
      expect(unauthorizedCalls, 1);
    });
  });
}
