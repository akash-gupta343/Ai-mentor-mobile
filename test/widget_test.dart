import 'package:ai_mentor/app.dart';
import 'package:ai_mentor/core/providers/core_providers.dart';
import 'package:ai_mentor/core/storage/secure_storage_service.dart';
import 'package:ai_mentor/core/theme/app_theme.dart';
import 'package:ai_mentor/features/auth/presentation/screens/splash_gate_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? _token;
  String? _provider;

  @override
  Future<void> clearAll() async {
    _token = null;
    _provider = null;
  }

  @override
  Future<String?> readAuthProvider() async => _provider;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeAuthProvider(String provider) async => _provider = provider;

  @override
  Future<void> writeToken(String token) async => _token = token;
}

void main() {
  testWidgets('AiMentorApp routes unauthenticated users to LoginScreen',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          tokenStorageProvider.overrideWithValue(_MemoryTokenStorage()),
        ],
        child: const AiMentorApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('SplashGateScreen hides startup CircularProgressIndicator loader',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const SplashGateScreen(),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
