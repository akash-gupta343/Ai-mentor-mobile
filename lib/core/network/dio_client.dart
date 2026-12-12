import 'package:dio/dio.dart';

import '../config/env_config.dart';
import '../storage/secure_storage_service.dart';
import 'auth_interceptor.dart';
import 'retry_interceptor.dart';

class DioClient {
  DioClient({
    required TokenStorage tokenStorage,
    required UnauthorizedCallback onUnauthorized,
    String? baseUrl,
    Dio? dio,
  }) : dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? EnvConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 60),
                sendTimeout: const Duration(seconds: 30),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    this.dio.interceptors.add(RetryInterceptor(dio: this.dio));
    this.dio.interceptors.add(
          AuthInterceptor(
            tokenStorage: tokenStorage,
            onUnauthorized: onUnauthorized,
          ),
        );
  }

  final Dio dio;
}
