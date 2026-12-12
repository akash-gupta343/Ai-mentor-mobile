import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../auth/models/user_model.dart';
import '../models/settings_models.dart';

class SettingsRepository {
  SettingsRepository(this._dio);

  final Dio _dio;

  Future<UserSettingsModel> fetchSettings() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/users/settings');
      return UserSettingsModel.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> updateSettings({
    bool? emailNotifications,
    bool? pushNotifications,
    bool? courseUpdates,
    bool? discussionReplies,
    bool? twoFactorAuth,
    bool? loginAlerts,
    String? theme,
    String? language,
  }) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        '/api/users/settings',
        data: {
          if (emailNotifications != null ||
              pushNotifications != null ||
              courseUpdates != null ||
              discussionReplies != null)
            'notifications': {
              if (emailNotifications != null)
                'emailNotifications': emailNotifications,
              if (pushNotifications != null)
                'pushNotifications': pushNotifications,
              if (courseUpdates != null) 'courseUpdates': courseUpdates,
              if (discussionReplies != null)
                'discussionReplies': discussionReplies,
            },
          if (twoFactorAuth != null || loginAlerts != null)
            'security': {
              if (twoFactorAuth != null) 'twoFactorAuth': twoFactorAuth,
              if (loginAlerts != null) 'loginAlerts': loginAlerts,
            },
          if (theme != null || language != null)
            'appearance': {
              if (theme != null) 'theme': theme,
              if (language != null) 'language': language,
            },
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<UserModel> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
    String? bio,
    File? avatarFile,
  }) async {
    try {
      final trimmedBio = bio?.trim();
      final formMap = <String, dynamic>{
        if (firstName != null && firstName.trim().isNotEmpty)
          'firstName': firstName.trim(),
        if (lastName != null && lastName.trim().isNotEmpty)
          'lastName': lastName.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (trimmedBio != null && trimmedBio.isNotEmpty) 'bio': trimmedBio,
      };
      if (avatarFile != null) {
        final fileName = avatarFile.uri.pathSegments.last;
        final ext = fileName.split('.').last.toLowerCase();
        final subtype =
            ext == 'png' ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');
        formMap['avatar'] = await MultipartFile.fromFile(
          avatarFile.path,
          filename: fileName,
          contentType: DioMediaType('image', subtype),
        );
      }
      final response = await _dio.put<Map<String, dynamic>>(
        '/api/users/profile',
        data: FormData.fromMap(formMap),
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = response.data ?? const <String, dynamic>{};
      final userJson =
          data['user'] is Map<String, dynamic> ? data['user'] as Map<String, dynamic> : data;
      return UserModel.fromJson(userJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<UserModel> removeAvatar() async {
    try {
      final response =
          await _dio.delete<Map<String, dynamic>>('/api/users/profile/avatar');
      final data = response.data ?? const <String, dynamic>{};
      final userJson =
          data['user'] is Map<String, dynamic> ? data['user'] as Map<String, dynamic> : data;
      return UserModel.fromJson(userJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/api/users/change-password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      return response.data?['message']?.toString() ??
          'Password updated successfully';
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteAccount() async {
    try {
      await _dio.delete<dynamic>('/api/users/delete-account');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<LearningPreferencesModel?> fetchPreferences() async {
    try {
      final response = await _dio.get<dynamic>('/api/preferences');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return LearningPreferencesModel.fromJson(data);
      }
      return null;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<LearningPreferencesModel> savePreferences({
    required LearningPreferencesModel preferences,
    required bool alreadyExists,
  }) async {
    try {
      final response = alreadyExists
          ? await _dio.put<Map<String, dynamic>>(
              '/api/preferences',
              data: preferences.toJson(),
            )
          : await _dio.post<Map<String, dynamic>>(
              '/api/preferences',
              data: preferences.toJson(),
            );
      return LearningPreferencesModel.fromJson(response.data ?? const {});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> submitCourseReport({
    required String reportType,
    String? subType,
    required String description,
    String? courseName,
    String? email,
    String? phone,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/api/course-reports',
        data: {
          'reportType': reportType,
          if (subType != null && subType.isNotEmpty) 'subType': subType,
          'description': description.trim(),
          if (courseName != null && courseName.trim().isNotEmpty)
            'courseName': courseName.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> submitContactUs({
    required String email,
    required String subject,
    required String message,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/contactus',
        data: {
          'email': email.trim(),
          'subject': subject.trim(),
          'message': message.trim(),
        },
      );
      return response.data?['message']?.toString() ??
          'Your message has been sent to our support team.';
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<DocChapter>> fetchDocs() async {
    try {
      final response = await _dio.get<List<dynamic>>('/api/docs');
      return (response.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DocChapter.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(dioProvider));
});

final userSettingsProvider =
    FutureProvider.autoDispose<UserSettingsModel>((ref) {
  return ref.watch(settingsRepositoryProvider).fetchSettings();
});

final learningPreferencesProvider =
    FutureProvider.autoDispose<LearningPreferencesModel?>((ref) {
  return ref.watch(settingsRepositoryProvider).fetchPreferences();
});

final docsChaptersProvider = FutureProvider.autoDispose<List<DocChapter>>((ref) {
  return ref.watch(settingsRepositoryProvider).fetchDocs();
});
