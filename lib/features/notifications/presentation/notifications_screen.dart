import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _runAction(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(notificationsListProvider);
      ref.invalidate(unreadNotificationsCountProvider);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsListProvider);
    final colors = context.appColors;
    final repo = ref.read(notificationsRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: () => _runAction(context, ref, repo.markAllRead),
            icon: const Icon(LucideIcons.checkCheck, size: 20),
          ),
          IconButton(
            tooltip: 'Clear all',
            onPressed: () => _runAction(context, ref, repo.clearAll),
            icon: const Icon(LucideIcons.trash2, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        child: notificationsAsync.when(
          loading: () => const SkeletonCardList(itemCount: 4, cardHeight: 84),
          error: (err, _) => ErrorRetryView(
            message: err.toString(),
            onRetry: () => ref.invalidate(notificationsListProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyStateView(
                icon: LucideIcons.bell,
                title: 'All caught up',
                subtitle:
                    'Course updates, certificates, and community replies will appear here.',
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(notificationsListProvider);
                ref.invalidate(unreadNotificationsCountProvider);
                await ref.read(notificationsListProvider.future);
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Card(
                    color: item.unread
                        ? colors.transcriptHighlight
                        : colors.cardSurface,
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(AppSpacing.md),
                      leading: CircleAvatar(
                        backgroundColor: item.unread
                            ? colors.brandTeal.withValues(alpha: 0.16)
                            : colors.altSurface,
                        child: Icon(
                          LucideIcons.bellRing,
                          size: 18,
                          color: item.unread
                              ? colors.brandTeal
                              : colors.textMuted,
                        ),
                      ),
                      title: Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: item.unread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(item.message),
                          if (item.createdAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              DateFormat.MMMd().add_jm().format(item.createdAt!),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                      onTap: item.unread
                          ? () => _runAction(
                                context,
                                ref,
                                () => repo.markRead(item.id),
                              )
                          : null,
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
