import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/complete_profile_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/splash_gate_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/community/presentation/community_screen.dart';
import '../../features/courses/presentation/course_detail_screen.dart';
import '../../features/courses/presentation/courses_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/learning/presentation/learning_workspace_screen.dart';
import '../../features/mentor/presentation/ai_mentor_chat_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/progress/presentation/analytics_screen.dart';
import '../../features/progress/presentation/certificates_screen.dart';
import '../../features/progress/presentation/watched_videos_screen.dart';
import '../../features/settings/presentation/documentation_screen.dart';
import '../../features/settings/presentation/preferences_wizard_screen.dart';
import '../../features/settings/presentation/report_issue_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/study_tools/presentation/code_explainer_screen.dart';
import '../../features/study_tools/presentation/flashcard_study_screen.dart';
import '../../features/study_tools/presentation/lesson_quiz_screen.dart';
import '../widgets/main_shell_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class _RouterRefreshListenable extends ChangeNotifier {
  _RouterRefreshListenable(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterRefreshListenable(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;

      const publicAuthPaths = {
        '/login',
        '/signup',
        '/forgot-password',
        '/reset-password',
      };
      final isPublicAuth = publicAuthPaths.contains(location) ||
          location.startsWith('/reset-password/');

      if (authState.status == AuthStatus.unknown) {
        return location == '/splash' ? null : '/splash';
      }

      if (!authState.isAuthenticated) {
        return isPublicAuth ? null : '/login';
      }

      if (authState.needsProfileCompletion) {
        return location == '/complete-profile' ? null : '/complete-profile';
      }

      if (location == '/splash' ||
          isPublicAuth ||
          location == '/complete-profile') {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashGateScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (_, _) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password/:token',
        builder: (_, state) => ResetPasswordScreen(
          initialToken: state.pathParameters['token'],
        ),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (_, _) => const CompleteProfileScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/courses',
                builder: (_, _) => const CoursesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/mentor',
                builder: (_, _) => const AiMentorChatScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/analytics',
                builder: (_, _) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/community',
                builder: (_, _) => const CommunityScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/courses/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => CourseDetailScreen(
          courseId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/learning/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => LearningWorkspaceScreen(
          courseId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
          initialLessonId:
              int.tryParse(state.uri.queryParameters['lessonId'] ?? ''),
          initialPositionSeconds:
              double.tryParse(state.uri.queryParameters['t'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/learning/:courseId/flashcards/:lessonId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => FlashcardStudyScreen(
          courseId: int.tryParse(state.pathParameters['courseId'] ?? '') ?? 0,
          lessonId: int.tryParse(state.pathParameters['lessonId'] ?? '') ?? 0,
          initialTranscript: state.extra as String?,
        ),
      ),
      GoRoute(
        path: '/learning/:courseId/quiz/:lessonId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => LessonQuizScreen(
          courseId: int.tryParse(state.pathParameters['courseId'] ?? '') ?? 0,
          lessonId: int.tryParse(state.pathParameters['lessonId'] ?? '') ?? 0,
          lessonText: state.extra as String?,
        ),
      ),
      GoRoute(
        path: '/code-explainer',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CodeExplainerScreen(),
      ),
      GoRoute(
        path: '/watched-videos',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const WatchedVideosScreen(),
      ),
      GoRoute(
        path: '/certificates',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const CertificatesScreen(),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/preferences',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PreferencesWizardScreen(),
      ),
      GoRoute(
        path: '/report',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ReportIssueScreen(),
      ),
      GoRoute(
        path: '/docs',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const DocumentationScreen(),
      ),
    ],
  );
});
