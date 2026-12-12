import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../models/mentor_models.dart';
import '../repositories/mentor_repository.dart';

final mentorRepositoryProvider = Provider<MentorRepository>((ref) {
  return MentorRepository(ref.watch(dioProvider));
});

class MentorState {
  const MentorState({
    required this.messages,
    this.context,
    this.isSending = false,
    this.rateLimitSeconds = 0,
    this.rateLimitMessage,
  });

  final List<ChatMessageModel> messages;
  final MentorContextSummary? context;
  final bool isSending;
  final int rateLimitSeconds;
  final String? rateLimitMessage;

  MentorState copyWith({
    List<ChatMessageModel>? messages,
    MentorContextSummary? context,
    bool? isSending,
    int? rateLimitSeconds,
    String? rateLimitMessage,
    bool clearRateLimit = false,
  }) {
    return MentorState(
      messages: messages ?? this.messages,
      context: context ?? this.context,
      isSending: isSending ?? this.isSending,
      rateLimitSeconds: rateLimitSeconds ?? this.rateLimitSeconds,
      rateLimitMessage: clearRateLimit
          ? null
          : (rateLimitMessage ?? this.rateLimitMessage),
    );
  }
}

class MentorNotifier extends Notifier<MentorState> {
  Timer? _cooldownTimer;

  static const List<String> quickPrompts = [
    'What courses am I enrolled in?',
    'Resume my current lesson',
    'Show my learning progress',
    'Summarize my learning preferences',
  ];

  @override
  MentorState build() {
    ref.onDispose(() => _cooldownTimer?.cancel());
    Future.microtask(loadContext);
    return MentorState(
      messages: [
        ChatMessageModel(
          id: 'welcome',
          role: 'model',
          text:
              'Hi! I am your AI Mentor. Ask me about your active lessons, concepts, study roadmap, or jump directly to any part of your workspace.',
          timestamp: DateTime.now(),
        ),
      ],
    );
  }

  Future<void> loadContext() async {
    try {
      final ctx = await ref.read(mentorRepositoryProvider).fetchContext();
      state = state.copyWith(context: ctx);
    } catch (_) {}
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isSending || state.rateLimitSeconds > 0) return;

    final userMessage = ChatMessageModel(
      id: '${DateTime.now().microsecondsSinceEpoch}-user',
      role: 'user',
      text: text,
      timestamp: DateTime.now(),
    );

    final priorTurns = state.messages
        .where((m) => !m.isError)
        .map((m) => m.toTurn())
        .toList();

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isSending: true,
      clearRateLimit: true,
    );

    try {
      final result = await ref.read(mentorRepositoryProvider).sendMessage(
            message: text,
            history: priorTurns,
          );
      final assistantMessage = ChatMessageModel(
        id: '${DateTime.now().microsecondsSinceEpoch}-model',
        role: 'model',
        text: result.reply,
        timestamp: DateTime.now(),
        route: result.route,
        lessonId: result.lessonId,
      );
      state = state.copyWith(
        messages: [...state.messages, assistantMessage],
        isSending: false,
      );
    } on ApiException catch (e) {
      if (e.isRateLimited) {
        _startRateLimitCooldown(e.retryAfterSeconds ?? 60, e.message);
      }
      final errorMessage = ChatMessageModel(
        id: '${DateTime.now().microsecondsSinceEpoch}-err',
        role: 'model',
        text: e.message,
        timestamp: DateTime.now(),
        isError: true,
      );
      state = state.copyWith(
        messages: [...state.messages, errorMessage],
        isSending: false,
      );
    } catch (_) {
      final errorMessage = ChatMessageModel(
        id: '${DateTime.now().microsecondsSinceEpoch}-err',
        role: 'model',
        text: 'Unable to reach AI Mentor right now. Please try again.',
        timestamp: DateTime.now(),
        isError: true,
      );
      state = state.copyWith(
        messages: [...state.messages, errorMessage],
        isSending: false,
      );
    }
  }

  void clearConversation() {
    state = state.copyWith(
      messages: [
        ChatMessageModel(
          id: 'welcome-${DateTime.now().millisecondsSinceEpoch}',
          role: 'model',
          text:
              'Started a fresh mentoring session. What topic or lesson would you like to explore?',
          timestamp: DateTime.now(),
        ),
      ],
      clearRateLimit: true,
    );
  }

  void _startRateLimitCooldown(int seconds, String message) {
    _cooldownTimer?.cancel();
    state = state.copyWith(
      rateLimitSeconds: seconds,
      rateLimitMessage: message,
    );
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.rateLimitSeconds <= 1) {
        timer.cancel();
        state = state.copyWith(rateLimitSeconds: 0, clearRateLimit: true);
      } else {
        state = state.copyWith(rateLimitSeconds: state.rateLimitSeconds - 1);
      }
    });
  }
}

final mentorProvider = NotifierProvider<MentorNotifier, MentorState>(
  MentorNotifier.new,
);
