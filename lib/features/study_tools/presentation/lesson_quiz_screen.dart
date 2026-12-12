import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../models/study_tools_models.dart';
import '../repositories/study_tools_repository.dart';

class LessonQuizScreen extends ConsumerStatefulWidget {
  const LessonQuizScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
    this.lessonText,
  });

  final int courseId;
  final int lessonId;
  final String? lessonText;

  @override
  ConsumerState<LessonQuizScreen> createState() => _LessonQuizScreenState();
}

class _LessonQuizScreenState extends ConsumerState<LessonQuizScreen> {
  List<QuizQuestion> _questions = const [];
  final Map<int, int> _selectedAnswers = {};
  bool _isLoading = true;
  bool _isSubmitted = false;
  bool _isRouteUnavailable = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    final content = (widget.lessonText ?? '').trim();
    if (content.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Open lesson notes or generate an AI video transcript before taking a quiz.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isRouteUnavailable = false;
      _selectedAnswers.clear();
      _isSubmitted = false;
    });

    try {
      final questions = await ref
          .read(studyToolsRepositoryProvider)
          .generateLessonQuiz(lessonContent: content);
      if (!mounted) return;
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isRouteUnavailable =
            e.statusCode == 404 || e.code == 'ROUTE_NOT_FOUND';
        _errorMessage = _isRouteUnavailable
            ? 'Quiz generation is not enabled on the connected backend server yet.'
            : e.message;
      });
    }
  }

  int get _score {
    var correct = 0;
    for (var i = 0; i < _questions.length; i++) {
      if (_selectedAnswers[i] == _questions[i].correctIndex) correct++;
    }
    return correct;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Lesson Quiz')),
      body: SafeArea(
        child: _isLoading
            ? const SkeletonCardList(itemCount: 3, cardHeight: 150)
            : _isRouteUnavailable
                ? EmptyStateView(
                    icon: LucideIcons.circleHelp,
                    title: 'Quiz Endpoint Unavailable',
                    subtitle: _errorMessage!,
                    actionLabel: 'Check Again',
                    onAction: _loadQuiz,
                  )
                : _errorMessage != null
                    ? ErrorRetryView(
                        message: _errorMessage!,
                        onRetry: _loadQuiz,
                      )
                    : _questions.isEmpty
                        ? EmptyStateView(
                            icon: LucideIcons.circleHelp,
                            title: 'No quiz questions generated',
                            subtitle: 'Try regenerating the quiz for this lesson.',
                            actionLabel: 'Regenerate',
                            onAction: _loadQuiz,
                          )
                        : ListView(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            children: [
                              if (_isSubmitted)
                                Container(
                                  margin: const EdgeInsets.only(
                                      bottom: AppSpacing.lg),
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  decoration: BoxDecoration(
                                    color: colors.brandTeal
                                        .withValues(alpha: 0.14),
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.lg),
                                    border: Border.all(color: colors.brandTeal),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(LucideIcons.award,
                                          color: colors.brandTeal),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Text(
                                          'Score: $_score / ${_questions.length}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _loadQuiz,
                                        child: const Text('Retake'),
                                      ),
                                    ],
                                  ),
                                ),
                              ...List.generate(_questions.length, (qIdx) {
                                final q = _questions[qIdx];
                                final picked = _selectedAnswers[qIdx];
                                return Card(
                                  margin: const EdgeInsets.only(
                                      bottom: AppSpacing.md),
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.all(AppSpacing.lg),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Q${qIdx + 1}. ${q.question}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const SizedBox(height: AppSpacing.md),
                                        ...List.generate(q.options.length,
                                            (optIdx) {
                                          final isSelected = picked == optIdx;
                                          final isCorrect =
                                              optIdx == q.correctIndex;
                                          Color? tileColor;
                                          if (_isSubmitted) {
                                            if (isCorrect) {
                                              tileColor = colors.success
                                                  .withValues(alpha: 0.14);
                                            } else if (isSelected) {
                                              tileColor = colors.error
                                                  .withValues(alpha: 0.14);
                                            }
                                          }
                                          return Container(
                                            margin: const EdgeInsets.only(
                                                bottom: AppSpacing.sm),
                                            decoration: BoxDecoration(
                                              color: tileColor,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppRadii.md),
                                              border: Border.all(
                                                color: isSelected
                                                    ? colors.actionBlue
                                                    : colors.border,
                                              ),
                                            ),
                                            child: RadioListTile<int>(
                                              value: optIdx,
                                              groupValue: picked,
                                              title: Text(q.options[optIdx]),
                                              onChanged: _isSubmitted
                                                  ? null
                                                  : (val) {
                                                      setState(() {
                                                        _selectedAnswers[qIdx] =
                                                            val!;
                                                      });
                                                    },
                                            ),
                                          );
                                        }),
                                        if (_isSubmitted &&
                                            q.explanation != null &&
                                            q.explanation!.isNotEmpty) ...[
                                          const SizedBox(height: AppSpacing.sm),
                                          Text(
                                            q.explanation!,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                    color: colors.textPrimary),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              if (!_isSubmitted)
                                ElevatedButton(
                                  onPressed: _selectedAnswers.length ==
                                          _questions.length
                                      ? () =>
                                          setState(() => _isSubmitted = true)
                                      : null,
                                  child: const Text('Submit Quiz'),
                                ),
                            ],
                          ),
      ),
    );
  }
}
