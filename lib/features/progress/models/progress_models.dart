class StudySessionPoint {
  const StudySessionPoint({
    required this.date,
    required this.hours,
  });

  final DateTime date;
  final double hours;

  factory StudySessionPoint.fromJson(Map<String, dynamic> json) {
    return StudySessionPoint(
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      hours: (json['hours'] as num?)?.toDouble() ?? 0,
    );
  }
}

class AnalyticsSummary {
  const AnalyticsSummary({
    required this.attendance,
    required this.avgMarks,
    required this.dailyHours,
    required this.totalCourses,
    required this.completedCourses,
    required this.totalHours,
    required this.daysStudied,
    required this.studySessions,
    required this.certificatesCount,
  });

  final double attendance;
  final double avgMarks;
  final double dailyHours;
  final int totalCourses;
  final int completedCourses;
  final double totalHours;
  final int daysStudied;
  final List<StudySessionPoint> studySessions;
  final int certificatesCount;

  static const AnalyticsSummary empty = AnalyticsSummary(
    attendance: 0,
    avgMarks: 0,
    dailyHours: 0,
    totalCourses: 0,
    completedCourses: 0,
    totalHours: 0,
    daysStudied: 0,
    studySessions: [],
    certificatesCount: 0,
  );

  factory AnalyticsSummary.fromJson(Map<String, dynamic> json) {
    final sessionsRaw = json['studySessions'];
    final sessions = <StudySessionPoint>[];
    if (sessionsRaw is List) {
      for (final item in sessionsRaw) {
        if (item is Map<String, dynamic>) {
          sessions.add(StudySessionPoint.fromJson(item));
        }
      }
    }
    final certs = json['certificates'];
    return AnalyticsSummary(
      attendance: (json['attendance'] as num?)?.toDouble() ?? 0,
      avgMarks: (json['avgMarks'] as num?)?.toDouble() ?? 0,
      dailyHours: (json['dailyHours'] as num?)?.toDouble() ?? 0,
      totalCourses: (json['totalCourses'] as num?)?.toInt() ?? 0,
      completedCourses: (json['completedCourses'] as num?)?.toInt() ?? 0,
      totalHours: (json['totalHours'] as num?)?.toDouble() ?? 0,
      daysStudied: (json['daysStudied'] as num?)?.toInt() ?? 0,
      studySessions: sessions,
      certificatesCount: certs is List ? certs.length : 0,
    );
  }
}

class CalendarTaskModel {
  const CalendarTaskModel({
    required this.id,
    required this.date,
    required this.text,
    required this.status,
  });

  final String id;
  final String date;
  final String text;
  final String status;

  factory CalendarTaskModel.fromJson(Map<String, dynamic> json) {
    return CalendarTaskModel(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Upcoming',
    );
  }
}

class CertificateCourseItem {
  const CertificateCourseItem({
    required this.courseId,
    required this.courseTitle,
    this.courseImage,
    required this.category,
    required this.isCompleted,
    required this.completedLessons,
    required this.totalLessons,
  });

  final int courseId;
  final String courseTitle;
  final String? courseImage;
  final String category;
  final bool isCompleted;
  final int completedLessons;
  final int totalLessons;

  double get ratio =>
      totalLessons > 0 ? (completedLessons / totalLessons).clamp(0.0, 1.0) : 0.0;

  factory CertificateCourseItem.fromJson(Map<String, dynamic> json) {
    return CertificateCourseItem(
      courseId: (json['courseId'] as num?)?.toInt() ??
          int.tryParse(json['courseId']?.toString() ?? '') ??
          0,
      courseTitle: json['courseTitle']?.toString() ?? 'Course',
      courseImage: json['courseImage']?.toString(),
      category: json['category']?.toString() ?? 'General',
      isCompleted: json['isCompleted'] == true,
      completedLessons: (json['completedLessons'] as num?)?.toInt() ?? 0,
      totalLessons: (json['totalLessons'] as num?)?.toInt() ?? 0,
    );
  }
}

class CertificatesOverview {
  const CertificatesOverview({
    required this.totalEnrolled,
    required this.completed,
    required this.certificatesEarned,
    required this.inProgress,
    required this.courses,
  });

  final int totalEnrolled;
  final int completed;
  final int certificatesEarned;
  final int inProgress;
  final List<CertificateCourseItem> courses;

  static const CertificatesOverview empty = CertificatesOverview(
    totalEnrolled: 0,
    completed: 0,
    certificatesEarned: 0,
    inProgress: 0,
    courses: [],
  );

  factory CertificatesOverview.fromJson(Map<String, dynamic> json) {
    final stats =
        json['stats'] is Map<String, dynamic> ? json['stats'] as Map<String, dynamic> : const {};
    final rawCourses = json['courses'];
    final items = <CertificateCourseItem>[];
    if (rawCourses is List) {
      for (final c in rawCourses) {
        if (c is Map<String, dynamic>) {
          items.add(CertificateCourseItem.fromJson(c));
        }
      }
    }
    return CertificatesOverview(
      totalEnrolled: (stats['totalEnrolled'] as num?)?.toInt() ?? 0,
      completed: (stats['completed'] as num?)?.toInt() ?? 0,
      certificatesEarned: (stats['certificatesEarned'] as num?)?.toInt() ?? 0,
      inProgress: (stats['inProgress'] as num?)?.toInt() ?? 0,
      courses: items,
    );
  }
}
