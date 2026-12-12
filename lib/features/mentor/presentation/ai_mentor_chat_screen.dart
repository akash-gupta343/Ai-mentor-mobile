import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../models/mentor_models.dart';
import '../providers/mentor_provider.dart';

class AiMentorChatBody extends ConsumerStatefulWidget {
  const AiMentorChatBody({
    super.key,
    this.isBottomSheet = false,
  });

  final bool isBottomSheet;

  @override
  ConsumerState<AiMentorChatBody> createState() => _AiMentorChatBodyState();
}

class _AiMentorChatBodyState extends ConsumerState<AiMentorChatBody> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? overrideText]) async {
    final text = overrideText ?? _inputController.text;
    if (text.trim().isEmpty) return;
    if (overrideText == null) _inputController.clear();
    await ref.read(mentorProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mentorProvider);
    final colors = context.appColors;

    ref.listen<int>(
      mentorProvider.select((s) => s.messages.length),
      (_, _) => _scrollToBottom(),
    );

    return Column(
      children: [
        if (state.rateLimitSeconds > 0 && state.rateLimitMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: RateLimitBanner(
              secondsRemaining: state.rateLimitSeconds,
              message: state.rateLimitMessage!,
            ),
          ),
        if (state.messages.length <= 2)
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              itemCount: MentorNotifier.quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, index) {
                final prompt = MentorNotifier.quickPrompts[index];
                return ActionChip(
                  label: Text(prompt),
                  onPressed: state.isSending || state.rateLimitSeconds > 0
                      ? null
                      : () => _send(prompt),
                );
              },
            ),
          ),
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: state.messages.length + (state.isSending ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              if (index == state.messages.length) {
                return const _TypingBubble();
              }
              final msg = state.messages[index];
              final target = MentorRouteMapper.mapWebRoute(
                msg.route,
                lessonId: msg.lessonId,
              );
              return _ChatBubble(
                message: msg,
                routeTarget: target,
                onNavigate: target == null
                    ? null
                    : () {
                        if (widget.isBottomSheet) {
                          Navigator.of(context).pop();
                        }
                        context.push(target.path);
                      },
              );
            },
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md +
                (widget.isBottomSheet
                    ? ScreenInsets.keyboardHeight(context)
                    : 0),
          ),
          decoration: BoxDecoration(
            color: colors.cardSurface,
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: ChatLimits.maxMessageLength,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Ask AI Mentor anything...',
                    counterText: '',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                height: 48,
                width: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: colors.actionBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                  ),
                  onPressed:
                      state.isSending || state.rateLimitSeconds > 0 ? null : _send,
                  child: const Icon(LucideIcons.sendHorizontal, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AiMentorChatScreen extends ConsumerWidget {
  const AiMentorChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contextSummary = ref.watch(mentorProvider).context;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/robot.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const BrandMark(size: 34),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('AI Mentor'),
                  if (contextSummary != null)
                    Text(
                      '${contextSummary.enrolledCount} active course(s)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New conversation',
            onPressed: () =>
                ref.read(mentorProvider.notifier).clearConversation(),
            icon: const Icon(LucideIcons.rotateCcw, size: 20),
          ),
        ],
      ),
      body: const SafeArea(
        child: AiMentorChatBody(),
      ),
    );
  }
}

class AiMentorBottomSheet extends ConsumerWidget {
  const AiMentorBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const AiMentorBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Center(
                  child: SheetTitleHeader(title: 'AI Mentor Assistant'),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/robot.png',
                      width: 30,
                      height: 30,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const BrandMark(size: 30),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Reset session',
                    onPressed: () =>
                        ref.read(mentorProvider.notifier).clearConversation(),
                    icon: Icon(
                      LucideIcons.rotateCcw,
                      size: 18,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          const Expanded(
            child: AiMentorChatBody(isBottomSheet: true),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    this.routeTarget,
    this.onNavigate,
  });

  final ChatMessageModel message;
  final MentorRouteTarget? routeTarget;
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isUser = message.isUser;

    final bubbleColor = isUser
        ? colors.actionBlue
        : (message.isError
            ? colors.error.withValues(alpha: 0.1)
            : colors.cardSurface);
    final textColor = isUser
        ? Colors.white
        : (message.isError ? colors.error : colors.textPrimary);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadii.lg),
              topRight: const Radius.circular(AppRadii.lg),
              bottomLeft: Radius.circular(isUser ? AppRadii.lg : AppRadii.xs),
              bottomRight: Radius.circular(isUser ? AppRadii.xs : AppRadii.lg),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: message.isError
                        ? colors.error.withValues(alpha: 0.4)
                        : colors.border,
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                message.text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: textColor,
                    ),
              ),
              if (routeTarget != null && onNavigate != null) ...[
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: onNavigate,
                  icon: Icon(
                    LucideIcons.arrowUpRight,
                    size: 16,
                    color: colors.brandTeal,
                  ),
                  label: Text(routeTarget!.label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: colors.cardSurface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.brandTeal,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'AI Mentor is thinking...',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
