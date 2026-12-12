import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/core_providers.dart';
import 'core/router/app_router.dart';
import 'core/services/system_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/system_bars.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/notifications/providers/notifications_provider.dart';

class AiMentorApp extends ConsumerStatefulWidget {
  const AiMentorApp({super.key});

  @override
  ConsumerState<AiMentorApp> createState() => _AiMentorAppState();
}

class _AiMentorAppState extends ConsumerState<AiMentorApp> {
  Timer? _notificationPollTimer;
  bool _permissionRequested = false;

  @override
  void dispose() {
    _notificationPollTimer?.cancel();
    super.dispose();
  }

  void _syncPolling(bool isAuthenticated) {
    if (!isAuthenticated) {
      _notificationPollTimer?.cancel();
      _notificationPollTimer = null;
      return;
    }

    if (!_permissionRequested) {
      _permissionRequested = true;
      unawaited(SystemNotificationService.requestPermissions());
    }

    _notificationPollTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        ref.invalidate(unreadNotificationsCountProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final isAuthenticated =
        ref.watch(authProvider.select((s) => s.isAuthenticated));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPolling(isAuthenticated);
    });

    return MaterialApp.router(
      title: 'AI Mentor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: LocaleNotifier.supportedLanguages.keys
          .map((code) => Locale(code))
          .toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: ScreenInsets.overlayStyleFor(brightness),
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: router,
    );
  }
}
