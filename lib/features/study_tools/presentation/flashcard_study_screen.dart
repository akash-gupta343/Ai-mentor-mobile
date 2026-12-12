import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../models/study_tools_models.dart';
import '../repositories/study_tools_repository.dart';

class FlashcardStudyScreen extends ConsumerStatefulWidget {
  const FlashcardStudyScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
    this.initialTranscript,
  });

  final int courseId;
  final int lessonId;
  final String? initialTranscript;

  @override
  ConsumerState<FlashcardStudyScreen> createState() =>
      _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends ConsumerState<FlashcardStudyScreen> {
  final _transcriptController = TextEditingController();
  FlashcardDeck? _deck;
  bool _isLoading = true;
  bool _isGenerating = false;
  String? _errorMessage;
  int _currentIndex = 0;
  bool _showBack = false;
  bool _showHint = false;
  int _cardCount = 5;

  @override
  void initState() {
    super.initState();
    _transcriptController.text = widget.initialTranscript ?? '';
    _loadDeck();
  }

  @override
  void dispose() {
    _transcriptController.dispose();
    super.dispose();
  }

  Future<void> _loadDeck() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final deck = await ref.read(studyToolsRepositoryProvider).fetchFlashcards(
            courseId: widget.courseId,
            lessonId: widget.lessonId,
          );
      if (!mounted) return;
      setState(() {
        _deck = deck;
        _isLoading = false;
        _currentIndex = 0;
        _showBack = false;
        _showHint = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _generateDeck() async {
    final transcript = _transcriptController.text.trim();
    if (transcript.length < 20) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Generate an AI lesson video first or paste at least 20 characters of lesson notes.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });
    try {
      final deck =
          await ref.read(studyToolsRepositoryProvider).generateFlashcards(
                courseId: widget.courseId,
                lessonId: widget.lessonId,
                transcript: transcript,
                count: _cardCount,
              );
      if (!mounted) return;
      setState(() {
        _deck = deck;
        _isGenerating = false;
        _currentIndex = 0;
        _showBack = false;
        _showHint = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _errorMessage = e.message;
      });
    }
  }

  Future<void> _toggleMastered(FlashcardItem card) async {
    final deck = _deck;
    if (deck == null) return;
    try {
      final updated =
          await ref.read(studyToolsRepositoryProvider).setCardMastered(
                deckId: deck.id,
                cardId: card.id,
                mastered: !card.mastered,
              );
      if (!mounted) return;
      setState(() => _deck = updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcard Study'),
        actions: [
          if (_deck != null)
            IconButton(
              tooltip: 'Regenerate deck',
              onPressed: () => setState(() => _deck = null),
              icon: const Icon(LucideIcons.sparkles, size: 20),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const SkeletonCardList(itemCount: 2, cardHeight: 200)
            : (_errorMessage != null && _deck == null)
                ? ErrorRetryView(message: _errorMessage!, onRetry: _loadDeck)
                : (_deck == null || _deck!.cards.isEmpty)
                    ? _buildGeneratorView(context, colors)
                    : _buildStudyView(context, colors),
      ),
    );
  }

  Widget _buildGeneratorView(BuildContext context, AppColors colors) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const EmptyStateView(
          icon: LucideIcons.layers,
          title: 'Create AI Flashcards',
          subtitle:
              'Turn this lesson transcript or notes into 5 to 10 active recall flashcards.',
        ),
        Text(
          'Number of cards: $_cardCount',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Slider(
          value: _cardCount.toDouble(),
          min: 5,
          max: 10,
          divisions: 5,
          label: '$_cardCount',
          activeColor: colors.brandTeal,
          onChanged: (val) => setState(() => _cardCount = val.round()),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _transcriptController,
          maxLines: 5,
          maxLength: 30000,
          decoration: const InputDecoration(
            labelText: 'Lesson transcript or notes',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ElevatedButton.icon(
          onPressed: _isGenerating ? null : _generateDeck,
          icon: const Icon(LucideIcons.sparkles, size: 18),
          label: Text(_isGenerating ? 'Generating...' : 'Generate Flashcards'),
        ),
      ],
    );
  }

  Widget _buildStudyView(BuildContext context, AppColors colors) {
    final deck = _deck!;
    final card = deck.cards[_currentIndex];
    final progress = (deck.masteredCount / deck.cards.length).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Card ${_currentIndex + 1} of ${deck.cards.length}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                '${deck.masteredCount}/${deck.cards.length} mastered',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.brandTeal,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: colors.brandTeal,
              backgroundColor: colors.altSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _showBack = !_showBack),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 280),
                tween: Tween<double>(begin: 0, end: _showBack ? math.pi : 0),
                builder: (context, angle, _) {
                  final showingBack = angle > math.pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..rotateY(showingBack ? math.pi : 0),
                      child: Card(
                        color: showingBack
                            ? colors.transcriptHighlight
                            : colors.cardSurface,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Chip(
                                label: Text(showingBack ? 'Answer' : 'Prompt'),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(
                                    child: Text(
                                      showingBack ? card.back : card.front,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                  ),
                                ),
                              ),
                              if (!showingBack &&
                                  card.hint != null &&
                                  card.hint!.isNotEmpty) ...[
                                if (_showHint)
                                  Text(
                                    'Hint: ${card.hint!}',
                                    textAlign: TextAlign.center,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  )
                                else
                                  TextButton.icon(
                                    onPressed: () =>
                                        setState(() => _showHint = true),
                                    icon: const Icon(LucideIcons.lightbulb,
                                        size: 16),
                                    label: const Text('Show Hint'),
                                  ),
                              ],
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Tap card to flip',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              IconButton.outlined(
                onPressed: _currentIndex > 0
                    ? () => setState(() {
                          _currentIndex--;
                          _showBack = false;
                          _showHint = false;
                        })
                    : null,
                icon: const Icon(LucideIcons.chevronLeft),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        card.mastered ? colors.success : colors.actionBlue,
                  ),
                  onPressed: () => _toggleMastered(card),
                  icon: Icon(
                    card.mastered ? LucideIcons.circleCheck : LucideIcons.check,
                    size: 18,
                  ),
                  label: Text(
                    card.mastered ? 'Mastered' : 'Mark Mastered',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              IconButton.outlined(
                onPressed: _currentIndex < deck.cards.length - 1
                    ? () => setState(() {
                          _currentIndex++;
                          _showBack = false;
                          _showHint = false;
                        })
                    : null,
                icon: const Icon(LucideIcons.chevronRight),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
