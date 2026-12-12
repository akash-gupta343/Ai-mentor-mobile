import '../utils/chat_history_formatter.dart';

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.route,
    this.lessonId,
    this.isError = false,
  });

  final String id;
  final String role;
  final String text;
  final DateTime timestamp;
  final String? route;
  final int? lessonId;
  final bool isError;

  bool get isUser => role == 'user';

  ChatTurn toTurn() => ChatTurn(role: role, text: text);
}

class MentorContextSummary {
  const MentorContextSummary({
    required this.userName,
    required this.enrolledCount,
    this.focusArea,
  });

  final String userName;
  final int enrolledCount;
  final String? focusArea;

  factory MentorContextSummary.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map ? json['user'] as Map : const {};
    final purchased = json['purchasedCourses'];
    final prefs = json['preferences'] is Map ? json['preferences'] as Map : const {};

    return MentorContextSummary(
      userName: user['name']?.toString() ?? 'Learner',
      enrolledCount: purchased is List ? purchased.length : 0,
      focusArea: prefs['focus_area']?.toString(),
    );
  }
}

class MentorRouteTarget {
  const MentorRouteTarget({
    required this.path,
    required this.label,
  });

  final String path;
  final String label;
}

class MentorRouteMapper {
  MentorRouteMapper._();

  static MentorRouteTarget? mapWebRoute(String? route, {int? lessonId}) {
    if (route == null || route.trim().isEmpty) return null;
    final clean = route.trim();

    if (clean.startsWith('/learning/')) {
      final idPart = clean.substring('/learning/'.length).split('?').first;
      final courseId = int.tryParse(idPart);
      if (courseId != null) {
        final query = lessonId != null ? '?lessonId=$lessonId' : '';
        return MentorRouteTarget(
          path: '/learning/$courseId$query',
          label: 'Open Lesson',
        );
      }
    }

    return switch (clean) {
      '/dashboard' => const MentorRouteTarget(
          path: '/dashboard',
          label: 'Open Dashboard',
        ),
      '/courses' => const MentorRouteTarget(
          path: '/courses',
          label: 'Browse Courses',
        ),
      '/analytics' => const MentorRouteTarget(
          path: '/analytics',
          label: 'View Analytics',
        ),
      '/discussions' => const MentorRouteTarget(
          path: '/community',
          label: 'Open Community',
        ),
      '/certificates' => const MentorRouteTarget(
          path: '/certificates',
          label: 'View Certificates',
        ),
      '/watchedvideos' => const MentorRouteTarget(
          path: '/watched-videos',
          label: 'Watched Videos',
        ),
      '/settings' => const MentorRouteTarget(
          path: '/settings',
          label: 'Open Settings',
        ),
      '/report' => const MentorRouteTarget(
          path: '/report',
          label: 'Report an Issue',
        ),
      '/code-explainer' => const MentorRouteTarget(
          path: '/code-explainer',
          label: 'Open Code Explainer',
        ),
      _ => null,
    };
  }
}
