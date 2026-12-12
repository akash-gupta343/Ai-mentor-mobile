import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/core_providers.dart';
import 'core/router/app_router.dart';
import 'core/services/system_notification_service.dart';
import 'features/auth/services/firebase_auth_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await FirebaseAuthBridge.tryInitialize();
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
    ],
  );
  await SystemNotificationService.initialize(
    onNotificationTap: () {
      container.read(goRouterProvider).push('/notifications');
    },
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const AiMentorApp(),
    ),
  );
}
