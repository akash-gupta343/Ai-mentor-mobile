import 'dart:io';

import 'package:ai_mentor/core/constants/app_constants.dart';
import 'package:ai_mentor/core/providers/core_providers.dart';
import 'package:ai_mentor/core/theme/app_theme.dart';
import 'package:ai_mentor/core/widgets/system_bars.dart';
import 'package:ai_mentor/features/auth/models/user_model.dart';
import 'package:ai_mentor/features/auth/providers/auth_provider.dart';
import 'package:ai_mentor/features/community/models/community_models.dart';
import 'package:ai_mentor/features/community/presentation/community_screen.dart';
import 'package:ai_mentor/features/community/providers/community_provider.dart';
import 'package:ai_mentor/features/courses/models/course_models.dart';
import 'package:ai_mentor/features/courses/presentation/course_detail_screen.dart';
import 'package:ai_mentor/features/courses/presentation/courses_screen.dart';
import 'package:ai_mentor/features/courses/providers/courses_provider.dart';
import 'package:ai_mentor/features/dashboard/presentation/dashboard_screen.dart';
import 'package:ai_mentor/features/dashboard/providers/dashboard_provider.dart';
import 'package:ai_mentor/features/mentor/models/mentor_models.dart';
import 'package:ai_mentor/features/mentor/presentation/ai_mentor_chat_screen.dart';
import 'package:ai_mentor/features/mentor/providers/mentor_provider.dart';
import 'package:ai_mentor/features/notifications/providers/notifications_provider.dart';
import 'package:ai_mentor/features/progress/models/progress_models.dart';
import 'package:ai_mentor/features/progress/presentation/analytics_screen.dart';
import 'package:ai_mentor/features/progress/providers/progress_provider.dart';
import 'package:ai_mentor/features/settings/models/settings_models.dart';
import 'package:ai_mentor/features/settings/presentation/settings_screen.dart';
import 'package:ai_mentor/features/settings/repositories/settings_repository.dart';
import 'package:ai_mentor/features/study_tools/models/study_tools_models.dart';
import 'package:ai_mentor/features/study_tools/presentation/flashcard_study_screen.dart';
import 'package:ai_mentor/features/study_tools/repositories/study_tools_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedInAuthNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return const AuthState(
      status: AuthStatus.authenticated,
      user: UserModel(
        id: 'user-1',
        firstName: 'Aarav',
        lastName: 'Sharma',
        name: 'Aarav Sharma',
        email: 'aarav@example.com',
        role: 'user',
        bio: 'Learning AI',
        isProfileComplete: true,
      ),
    );
  }
}

class _StubMentorNotifier extends MentorNotifier {
  @override
  MentorState build() {
    return MentorState(
      messages: [
        ChatMessageModel(
          id: '1',
          role: 'model',
          text: 'You can open your courses right here.',
          timestamp: DateTime(2026, 12, 8),
          route: '/courses',
        ),
      ],
    );
  }

  @override
  Future<void> loadContext() async {}
}

class _StubStudyToolsRepo extends StudyToolsRepository {
  _StubStudyToolsRepo() : super(Dio());

  @override
  Future<FlashcardDeck?> fetchFlashcards({
    required int courseId,
    required int lessonId,
  }) async {
    return const FlashcardDeck(
      id: 'deck-1',
      courseId: 1,
      lessonId: 10,
      cards: [
        FlashcardItem(
          id: 'c1',
          front: 'What is Gradient Descent?',
          back: 'An iterative optimization algorithm minimizing loss.',
          hint: 'Think slope',
        ),
      ],
    );
  }
}

class _StubSettingsRepo extends SettingsRepository {
  _StubSettingsRepo() : super(Dio());

  @override
  Future<UserModel> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
    String? bio,
    File? avatarFile,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final first = (firstName ?? 'Aarav').trim();
    final last = (lastName ?? 'Sharma').trim();
    return UserModel(
      id: 'user-1',
      firstName: first,
      lastName: last,
      name: '$first $last',
      email: (email ?? 'aarav@example.com').trim(),
      role: 'user',
      bio: (bio ?? '').trim(),
      isProfileComplete: true,
    );
  }
}

void main() {
  testWidgets('DashboardScreen renders KPI cards, hero banner, and quick actions',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final snapshot = DashboardSnapshot(
      catalog: const [
        CourseSummary(
          id: 1,
          title: 'Python For AI',
          category: 'AI',
          level: 'Beginner',
          lessonsCount: 12,
          priceValue: 0,
        ),
      ],
      myCourses: const [
        CourseSummary(
          id: 1,
          title: 'Python For AI',
          category: 'AI',
          level: 'Beginner',
          lessonsCount: 12,
          priceValue: 0,
        ),
      ],
      analytics: AnalyticsSummary(
        attendance: 92,
        avgMarks: 88,
        dailyHours: 1.5,
        totalCourses: 1,
        completedCourses: 0,
        totalHours: 14.5,
        daysStudied: 6,
        studySessions: [
          StudySessionPoint(date: DateTime.now(), hours: 1.5),
        ],
        certificatesCount: 1,
      ),
      certificates: const CertificatesOverview(
        totalEnrolled: 1,
        completed: 1,
        certificatesEarned: 1,
        inProgress: 0,
        courses: [],
      ),
      tasks: const [
        CalendarTaskModel(
          id: 't1',
          date: '2026-12-08',
          text: 'Review NumPy broadcasting',
          status: 'Upcoming',
        ),
      ],
      totalCoursesCount: 1,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_SignedInAuthNotifier.new),
          unreadNotificationsCountProvider.overrideWith((_) async => 2),
          dashboardProvider.overrideWith((_) async => snapshot),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Python For AI'), findsAtLeastNWidgets(1));
    expect(find.text('14.5'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Quick Actions'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Quick Actions'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Review NumPy broadcasting'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Review NumPy broadcasting'), findsOneWidget);
  });

  testWidgets('AiMentorChatScreen shows deep-link action button for returned route',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          mentorProvider.overrideWith(_StubMentorNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AiMentorChatScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Browse Courses'), findsOneWidget);
  });

  testWidgets('FlashcardStudyScreen displays prompt and flips to reveal answer',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          studyToolsRepositoryProvider.overrideWithValue(_StubStudyToolsRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FlashcardStudyScreen(courseId: 1, lessonId: 10),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('What is Gradient Descent?'), findsOneWidget);
    await tester.tap(find.text('What is Gradient Descent?'));
    await tester.pumpAndSettle();

    expect(
      find.text('An iterative optimization algorithm minimizing loss.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'SettingsScreen displays v0.1, legal links, updated profile & password sheets, and omits repo link',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_SignedInAuthNotifier.new),
          settingsRepositoryProvider.overrideWithValue(_StubSettingsRepo()),
          userSettingsProvider.overrideWith(
            (_) async => const UserSettingsModel(),
          ),
        ],
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(800, 600),
            viewPadding: EdgeInsets.only(top: 44, bottom: 48),
            padding: EdgeInsets.only(top: 44, bottom: 48),
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profile & Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.byTooltip('Close'), findsNothing);
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    final saveRect = tester.getRect(find.text('Save Changes'));
    expect(saveRect.bottom <= 600 - 48, isTrue);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'First name'),
      'Updated',
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Updated Sharma'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(AppMeta.versionLabel),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('v0.1'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('Open Source Repository'), findsNothing);
    expect(find.text('Contact Support'), findsOneWidget);

    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('Understood'), findsOneWidget);
    final understoodRect = tester.getRect(find.text('Understood'));
    expect(understoodRect.bottom <= 600 - 48, isTrue);
    await tester.tap(find.text('Understood'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Change Password'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Change Password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm new password'), findsOneWidget);
    expect(find.text('One uppercase letter (A-Z)'), findsOneWidget);
    expect(find.text('Update Password'), findsOneWidget);
  });

  testWidgets('CoursesScreen filter sheet scrolls cleanly without overflow',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final courses = <CourseSummary>[
      for (var i = 0; i < 10; i++)
        CourseSummary(
          id: i + 1,
          title: 'Course $i',
          category: 'Category $i Engineering & Applied Science',
          level: ['Beginner', 'Intermediate', 'Advanced', 'Expert'][i % 4],
          lessonsCount: 5,
          priceValue: 0,
        ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_SignedInAuthNotifier.new),
          coursesCatalogProvider.overrideWith((_) async => courses),
        ],
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 560),
            viewPadding: EdgeInsets.only(top: 24, bottom: 48),
            padding: EdgeInsets.only(top: 24, bottom: 48),
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const CoursesScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter courses'));
    await tester.pumpAndSettle();

    expect(find.text('Filter Courses'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScreenInsets reads statusBarHeight and navigationBarHeight',
      (WidgetTester tester) async {
    late double topHeight;
    late double bottomHeight;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          viewPadding: EdgeInsets.only(top: 47, bottom: 34),
        ),
        child: Builder(
          builder: (context) {
            topHeight = ScreenInsets.statusBarHeight(context);
            bottomHeight = ScreenInsets.navigationBarHeight(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(topHeight, 47);
    expect(bottomHeight, 34);
  });

  testWidgets('ScreenInsets detects gesture mode and avoids double bottom padding',
      (WidgetTester tester) async {
    late bool threeButtonIsGesture;
    late bool androidGestureIsGesture;
    late double gestureSheetPad;
    late EdgeInsets safeConsumedListPad;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          viewPadding: EdgeInsets.only(top: 24, bottom: 48),
          padding: EdgeInsets.only(top: 24, bottom: 48),
        ),
        child: Builder(
          builder: (context) {
            threeButtonIsGesture = ScreenInsets.isGestureNavigation(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(threeButtonIsGesture, isFalse);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          viewPadding: EdgeInsets.only(top: 24, bottom: 24),
          padding: EdgeInsets.only(top: 24, bottom: 0),
          systemGestureInsets: EdgeInsets.only(left: 20, right: 20, bottom: 24),
        ),
        child: Builder(
          builder: (context) {
            androidGestureIsGesture = ScreenInsets.isGestureNavigation(context);
            gestureSheetPad = ScreenInsets.sheetBottomPadding(context);
            safeConsumedListPad = ScreenInsets.listPadding(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(androidGestureIsGesture, isTrue);
    expect(gestureSheetPad, 18.0);
    expect(safeConsumedListPad.bottom, 12.0);
  });

  testWidgets('Analytics Add Task sheet exposes Cancel button alongside Add Task',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_SignedInAuthNotifier.new),
          analyticsProvider.overrideWith(
            (_) async => AnalyticsSummary.empty,
          ),
          calendarTasksProvider.overrideWith((_) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AnalyticsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Add Task'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Add Task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();

    expect(find.text('Add Study Task'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add Study Task'), findsNothing);
  });

  testWidgets('Community Post sheet exposes Cancel button alongside Publish Post',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_SignedInAuthNotifier.new),
          globalPostsProvider(
            const (category: 'All Categories', sort: 'latest'),
          ).overrideWith((_) async => const <CommunityPost>[]),
          courseRoomsProvider.overrideWith((_) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CommunityScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();

    expect(find.text('New Global Discussion'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Publish Post'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('New Global Discussion'), findsNothing);
  });

  testWidgets('CourseDetailScreen shows Razorpay & Stripe gateway options for paid courses',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    const paidCourse = CourseSummary(
      id: 99,
      title: 'Deep Learning Systems',
      category: 'AI & ML',
      level: 'Advanced',
      lessonsCount: 16,
      priceValue: 499,
      currency: 'INR',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(_SignedInAuthNotifier.new),
          courseDetailProvider(99).overrideWith((_) async => paidCourse),
          courseFeedbackProvider(99).overrideWith((_) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CourseDetailScreen(courseId: 99),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Enroll Now'));
    await tester.pumpAndSettle();

    expect(find.text('Select Payment Method'), findsOneWidget);
    expect(find.text('Pay with Razorpay'), findsOneWidget);
    expect(find.text('Pay with Stripe'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Select Payment Method'), findsNothing);
  });
}
