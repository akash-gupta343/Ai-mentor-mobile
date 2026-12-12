class WatchHistoryEntry {
  const WatchHistoryEntry({
    required this.title,
    this.thumbnail,
    required this.currentTime,
    required this.duration,
    required this.formattedDuration,
    required this.progressPercent,
    this.lastWatched,
    required this.status,
  });

  final String title;
  final String? thumbnail;
  final double currentTime;
  final double duration;
  final String formattedDuration;
  final double progressPercent;
  final DateTime? lastWatched;
  final String status;

  factory WatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    return WatchHistoryEntry(
      title: json['title']?.toString() ?? '',
      thumbnail: json['thumbnail']?.toString(),
      currentTime: (json['currentTime'] as num?)?.toDouble() ?? 0,
      duration: (json['duration'] as num?)?.toDouble() ?? 0,
      formattedDuration: json['formattedDuration']?.toString() ?? '0:00',
      progressPercent: (json['progressPercent'] as num?)?.toDouble() ?? 0,
      lastWatched: json['lastWatched'] != null
          ? DateTime.tryParse(json['lastWatched'].toString())
          : null,
      status: json['status']?.toString() ?? 'in-progress',
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        if (thumbnail != null) 'thumbnail': thumbnail,
        'currentTime': currentTime,
        'duration': duration,
        'formattedDuration': formattedDuration,
        'progressPercent': progressPercent,
        if (lastWatched != null) 'lastWatched': lastWatched!.toIso8601String(),
        'status': status,
      };
}

class LessonDataEntry {
  const LessonDataEntry({
    this.celebrity,
    this.aiVideoUrl,
    this.generatedTextContent,
    this.transcriptName,
    this.watchHistory,
  });

  final String? celebrity;
  final String? aiVideoUrl;
  final String? generatedTextContent;
  final String? transcriptName;
  final WatchHistoryEntry? watchHistory;

  factory LessonDataEntry.fromJson(Map<String, dynamic> json) {
    return LessonDataEntry(
      celebrity: json['celebrity']?.toString(),
      aiVideoUrl: json['aiVideoUrl']?.toString(),
      generatedTextContent: json['generatedTextContent']?.toString(),
      transcriptName: json['transcriptName']?.toString(),
      watchHistory: json['watchHistory'] is Map<String, dynamic>
          ? WatchHistoryEntry.fromJson(
              json['watchHistory'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        if (celebrity != null) 'celebrity': celebrity,
        if (aiVideoUrl != null) 'aiVideoUrl': aiVideoUrl,
        if (generatedTextContent != null)
          'generatedTextContent': generatedTextContent,
        if (transcriptName != null) 'transcriptName': transcriptName,
        if (watchHistory != null) 'watchHistory': watchHistory!.toJson(),
      };
}

class CurrentLessonRef {
  const CurrentLessonRef({
    required this.lessonId,
    this.moduleTitle,
  });

  final int lessonId;
  final String? moduleTitle;

  factory CurrentLessonRef.fromJson(Map<String, dynamic> json) {
    return CurrentLessonRef(
      lessonId: _parseInt(json['lessonId']),
      moduleTitle: json['moduleTitle']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        if (moduleTitle != null) 'moduleTitle': moduleTitle,
      };
}

class CompletedLessonRef {
  const CompletedLessonRef({
    required this.lessonId,
    this.completedAt,
  });

  final int lessonId;
  final DateTime? completedAt;

  factory CompletedLessonRef.fromJson(Map<String, dynamic> json) {
    return CompletedLessonRef(
      lessonId: _parseInt(json['lessonId']),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
      };
}

class CourseProgress {
  const CourseProgress({
    this.currentLesson,
    this.completedLessons = const [],
    this.lessonData = const {},
  });

  final CurrentLessonRef? currentLesson;
  final List<CompletedLessonRef> completedLessons;
  final Map<String, LessonDataEntry> lessonData;

  factory CourseProgress.fromJson(Map<String, dynamic> json) {
    final completedRaw = json['completedLessons'];
    final completed = <CompletedLessonRef>[];
    if (completedRaw is List) {
      for (final item in completedRaw) {
        if (item is Map<String, dynamic>) {
          completed.add(CompletedLessonRef.fromJson(item));
        } else if (item is int) {
          completed.add(CompletedLessonRef(lessonId: item));
        }
      }
    }

    final lessonDataRaw = json['lessonData'];
    final lessonData = <String, LessonDataEntry>{};
    if (lessonDataRaw is Map) {
      lessonDataRaw.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          lessonData[key.toString()] = LessonDataEntry.fromJson(value);
        }
      });
    }

    return CourseProgress(
      currentLesson: json['currentLesson'] is Map<String, dynamic>
          ? CurrentLessonRef.fromJson(
              json['currentLesson'] as Map<String, dynamic>,
            )
          : null,
      completedLessons: completed,
      lessonData: lessonData,
    );
  }

  Map<String, dynamic> toJson() => {
        if (currentLesson != null) 'currentLesson': currentLesson!.toJson(),
        'completedLessons': completedLessons.map((e) => e.toJson()).toList(),
        'lessonData': lessonData.map((k, v) => MapEntry(k, v.toJson())),
      };
}

class PurchasedCourse {
  const PurchasedCourse({
    required this.courseId,
    required this.courseTitle,
    this.purchaseDate,
    this.progress = const CourseProgress(),
  });

  final int courseId;
  final String courseTitle;
  final DateTime? purchaseDate;
  final CourseProgress progress;

  factory PurchasedCourse.fromJson(Map<String, dynamic> json) {
    return PurchasedCourse(
      courseId: _parseInt(json['courseId']),
      courseTitle: json['courseTitle']?.toString() ?? 'Course',
      purchaseDate: json['purchaseDate'] != null
          ? DateTime.tryParse(json['purchaseDate'].toString())
          : null,
      progress: json['progress'] is Map<String, dynamic>
          ? CourseProgress.fromJson(json['progress'] as Map<String, dynamic>)
          : const CourseProgress(),
    );
  }

  Map<String, dynamic> toJson() => {
        'courseId': courseId,
        'courseTitle': courseTitle,
        if (purchaseDate != null)
          'purchaseDate': purchaseDate!.toIso8601String(),
        'progress': progress.toJson(),
      };
}

class UserModel {
  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.name,
    required this.email,
    required this.role,
    this.status = 'active',
    this.bio = '',
    this.avatarUrl,
    required this.isProfileComplete,
    this.isGoogleUser = false,
    this.googleId,
    this.hasPassword = true,
    this.purchasedCourses = const [],
  });

  final String id;
  final String firstName;
  final String lastName;
  final String name;
  final String email;
  final String role;
  final String status;
  final String bio;
  final String? avatarUrl;
  final bool isProfileComplete;
  final bool isGoogleUser;
  final String? googleId;
  final bool hasPassword;
  final List<PurchasedCourse> purchasedCourses;

  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    final combined = '$firstName $lastName'.trim();
    return combined.isNotEmpty ? combined : email;
  }

  bool isEnrolledIn(int courseId) =>
      purchasedCourses.any((course) => course.courseId == courseId);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final purchasedRaw = json['purchasedCourses'];
    final purchased = <PurchasedCourse>[];
    if (purchasedRaw is List) {
      for (final item in purchasedRaw) {
        if (item is Map<String, dynamic>) {
          purchased.add(PurchasedCourse.fromJson(item));
        }
      }
    }

    final googleId = json['googleId']?.toString();
    return UserModel(
      id: json['id']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      status: json['status']?.toString() ?? 'active',
      bio: json['bio']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString(),
      isProfileComplete: json['isProfileComplete'] == true,
      isGoogleUser: json['isGoogleUser'] == true ||
          (googleId != null && googleId.isNotEmpty),
      googleId: googleId,
      hasPassword: json['hasPassword'] != false,
      purchasedCourses: purchased,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'name': name,
        'email': email,
        'role': role,
        'status': status,
        'bio': bio,
        'avatar_url': avatarUrl,
        'isProfileComplete': isProfileComplete,
        'isGoogleUser': isGoogleUser,
        'googleId': googleId,
        'hasPassword': hasPassword,
        'purchasedCourses': purchasedCourses.map((e) => e.toJson()).toList(),
      };

  UserModel copyWith({
    String? firstName,
    String? lastName,
    String? name,
    String? email,
    String? bio,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    bool? isProfileComplete,
    bool? hasPassword,
    List<PurchasedCourse>? purchasedCourses,
  }) {
    return UserModel(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role,
      status: status,
      bio: bio ?? this.bio,
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
      isGoogleUser: isGoogleUser,
      googleId: googleId,
      hasPassword: hasPassword ?? this.hasPassword,
      purchasedCourses: purchasedCourses ?? this.purchasedCourses,
    );
  }
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
