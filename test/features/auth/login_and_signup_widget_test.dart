import 'package:ai_mentor/core/providers/core_providers.dart';
import 'package:ai_mentor/core/storage/secure_storage_service.dart';
import 'package:ai_mentor/core/theme/app_colors.dart';
import 'package:ai_mentor/core/theme/app_theme.dart';
import 'package:ai_mentor/features/auth/models/user_model.dart';
import 'package:ai_mentor/features/auth/presentation/screens/complete_profile_screen.dart';
import 'package:ai_mentor/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ai_mentor/features/auth/presentation/screens/login_screen.dart';
import 'package:ai_mentor/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:ai_mentor/features/auth/presentation/screens/signup_screen.dart';
import 'package:ai_mentor/features/auth/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestTokenStorage implements TokenStorage {
  @override
  Future<void> clearAll() async {}

  @override
  Future<String?> readAuthProvider() async => null;

  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> writeAuthProvider(String provider) async {}

  @override
  Future<void> writeToken(String token) async {}
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier({this.initialState = const AuthState(status: AuthStatus.unauthenticated)});

  final AuthState initialState;
  String? lastLoginEmail;

  @override
  AuthState build() => initialState;

  @override
  Future<bool> login({required String email, required String password}) async {
    lastLoginEmail = email;
    return true;
  }
}

void main() {
  testWidgets('LoginScreen validates empty fields and submits credentials',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final notifier = _FakeAuthNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
          authProvider.overrideWith(() => notifier),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Mentor'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/images/upto.png',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/icons/app_icon.png',
      ),
      findsNothing,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'learner@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).last,
      'Mentor@2026',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(notifier.lastLoginEmail, 'learner@example.com');
  });

  testWidgets('SignUpScreen renders live PasswordChecklist rules',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SignUpScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Mentor'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/images/upto.png',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/icons/app_icon.png',
      ),
      findsNothing,
    );
    expect(find.text('Choose a username'), findsOneWidget);
    expect(find.text('Password Requirements'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
  });

  testWidgets('LoginScreen exposes Privacy Policy and Terms bottom sheets',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('1. Information We Collect'), findsOneWidget);
    expect(find.text('Understood'), findsOneWidget);

    await tester.tap(find.text('Understood'));
    await tester.pumpAndSettle();
    expect(find.text('1. Information We Collect'), findsNothing);

    await tester.ensureVisible(find.text('Terms & Conditions'));
    await tester.tap(find.text('Terms & Conditions'));
    await tester.pumpAndSettle();
    expect(find.text('1. Account & Eligibility'), findsOneWidget);
    expect(find.text('Understood'), findsOneWidget);

    await tester.tap(find.text('Understood'));
    await tester.pumpAndSettle();
    expect(find.text('1. Account & Eligibility'), findsNothing);
  });

  testWidgets('CompleteProfileScreen matches auth design and omits Sign Out',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final notifier = _FakeAuthNotifier(
      initialState: const AuthState(
        status: AuthStatus.authenticated,
        user: UserModel(
          id: 'u1',
          firstName: 'Maya',
          lastName: 'Rao',
          name: 'Maya Rao',
          email: 'maya@example.com',
          role: 'user',
          isProfileComplete: false,
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
          authProvider.overrideWith(() => notifier),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CompleteProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Mentor'), findsOneWidget);
    expect(find.text('Complete your profile'), findsOneWidget);
    expect(find.text('Sign Out'), findsNothing);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Save & Continue'), findsOneWidget);
  });

  testWidgets(
      'ForgotPasswordScreen and ResetPasswordScreen place Back to Sign In below primary CTA',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ForgotPasswordScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Mentor'), findsOneWidget);
    expect(find.byTooltip('Back to Sign In'), findsNothing);
    final sendRect = tester.getRect(find.text('Send Reset Link'));
    final backRect = tester.getRect(find.text('Back to Sign In'));
    expect(backRect.top > sendRect.bottom, isTrue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ResetPasswordScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Mentor'), findsOneWidget);
    expect(find.byTooltip('Back to Sign In'), findsNothing);
    final updateRect = tester.getRect(find.text('Update Password'));
    final resetBackRect = tester.getRect(find.text('Back to Sign In'));
    expect(resetBackRect.top > updateRect.bottom, isTrue);
  });

  testWidgets(
      'Auth screens adapt AI Mentor text and UptoSkills logo to dark mode without white backdrop',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final screens = <Widget>[
      const LoginScreen(),
      const SignUpScreen(),
      const CompleteProfileScreen(),
      const ForgotPasswordScreen(),
      const ResetPasswordScreen(),
    ];

    for (final screen in screens) {
      final isCompleteProfile = screen is CompleteProfileScreen;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            tokenStorageProvider.overrideWithValue(_TestTokenStorage()),
            authProvider.overrideWith(
              () => _FakeAuthNotifier(
                initialState: isCompleteProfile
                    ? const AuthState(
                        status: AuthStatus.authenticated,
                        user: UserModel(
                          id: 'u1',
                          firstName: 'Test',
                          lastName: 'User',
                          name: 'Test User',
                          email: 't@e.com',
                          role: 'user',
                          isProfileComplete: false,
                        ),
                      )
                    : const AuthState(status: AuthStatus.unauthenticated),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: screen,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final titleFinder = find.text('AI Mentor');
      expect(titleFinder, findsOneWidget);
      final titleWidget = tester.widget<Text>(titleFinder);
      expect(titleWidget.style?.color, AppColors.dark.textPrimary);

      final titleContext = tester.element(titleFinder);
      expect(
        Theme.of(titleContext).textTheme.headlineLarge?.color,
        AppColors.dark.textPrimary,
      );
      expect(
        Theme.of(titleContext).inputDecorationTheme.fillColor,
        AppColors.dark.inputSurface,
      );
      expect(AppColors.dark.inputSurface, AppColors.dark.scaffoldCanvas);
      expect(AppColors.dark.inputSurface, isNot(AppColors.dark.border));

      final logoFinder = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/images/upto.png',
      );
      expect(logoFinder, findsOneWidget);

      final whiteBoxFinder = find.ancestor(
        of: logoFinder,
        matching: find.byWidgetPredicate((w) {
          if (w is! Container) return false;
          final decoration = w.decoration;
          if (decoration is BoxDecoration && decoration.color != null) {
            final c = decoration.color!;
            return c.r > 0.9 && c.g > 0.9 && c.b > 0.9;
          }
          return false;
        }),
      );
      expect(whiteBoxFinder, findsNothing);
    }
  });
}
