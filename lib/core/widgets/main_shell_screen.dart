import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/core_providers.dart';
import '../widgets/stitch_widgets.dart';

class MainShellScreen extends ConsumerWidget {
  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;

    return Scaffold(
      body: Column(
        children: [
          if (!isOnline)
            const SafeArea(
              bottom: false,
              child: OfflineBanner(),
            ),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.house),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.bookOpen),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.sparkles),
            label: 'Mentor',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.chartColumn),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.messagesSquare),
            label: 'Community',
          ),
        ],
      ),
    );
  }
}
