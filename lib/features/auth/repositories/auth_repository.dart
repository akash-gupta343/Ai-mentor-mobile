import 'dart:io';

import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../models/user_model.dart';

class AuthResult {
  const AuthResult({
    required this.user,
    required this.token,
    required this.isNewUser,
  });

  final UserModel user;
  final String token;
  final bool isNewUser;
}

class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      return _parseAuthResult(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AuthResult> register({
    required String firstName,
    required String lastName,
    String? username,
    required String email,
    required String password,
  }) async {
    final trimmedFirst = firstName.trim();
    final trimmedLast = lastName.trim();
    final trimmedUser = username?.trim() ?? '';
    final resolvedName = trimmedUser.isNotEmpty
        ? trimmedUser
        : '$trimmedFirst $trimmedLast'.trim();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/register',
        data: {
          'firstName': trimmedFirst,
          'lastName': trimmedLast,
          'name': resolvedName,
          'email': email.trim(),
          'password': password,
        },
      );
      return _parseAuthResult(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AuthResult> googleLogin({required String idToken}) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/google-login',
        data: {'idToken': idToken},
      );
      return _parseAuthResult(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> forgotPassword({required String email}) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/forgot-password',
        data: {'email': email.trim()},
      );
      return response.data?['message']?.toString() ??
          'If an account exists with that email, a reset link has been sent.';
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> resetPassword({
    required String token,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/reset-password/$token',
        data: {'password': password},
      );
      return response.data?['message']?.toString() ??
          'Password updated successfully';
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<UserModel> fetchProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/users/profile',
      );
      final data = response.data;
      if (data == null) {
        throw const ApiException(
          code: 'EMPTY_RESPONSE',
          message: 'Profile response was empty.',
        );
      }
      return UserModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<UserModel> completeProfile({
    required String bio,
    String? firstName,
    String? lastName,
    String? password,
    File? avatarFile,
  }) async {
    try {
      final formMap = <String, dynamic>{
        'bio': bio.trim(),
        if (firstName != null && firstName.trim().isNotEmpty)
          'firstName': firstName.trim(),
        if (lastName != null && lastName.trim().isNotEmpty)
          'lastName': lastName.trim(),
        if (password != null && password.isNotEmpty) 'password': password,
      };
      if (avatarFile != null) {
        formMap['avatar'] = await MultipartFile.fromFile(
          avatarFile.path,
          filename: avatarFile.uri.pathSegments.last,
        );
      }
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/users/complete-profile',
        data: FormData.fromMap(formMap),
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = response.data;
      if (data == null) {
        throw const ApiException(
          code: 'EMPTY_RESPONSE',
          message: 'Complete profile response was empty.',
        );
      }
      final userJson =
          data['user'] is Map<String, dynamic> ? data['user'] as Map<String, dynamic> : data;
      return UserModel.fromJson(userJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  AuthResult _parseAuthResult(Map<String, dynamic>? data) {
    if (data == null) {
      throw const ApiException(
        code: 'EMPTY_RESPONSE',
        message: 'Authentication response was empty.',
      );
    }
    final token = data['token']?.toString() ?? '';
    if (token.isEmpty) {
      throw const ApiException(
        code: 'MISSING_TOKEN',
        message: 'Authentication response did not include an access token.',
      );
    }
    return AuthResult(
      user: UserModel.fromJson(data),
      token: token,
      isNewUser: data['isNewUser'] == true,
    );
  }
}
