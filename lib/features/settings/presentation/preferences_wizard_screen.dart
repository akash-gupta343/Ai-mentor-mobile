import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../models/settings_models.dart';
import '../repositories/settings_repository.dart';

class PreferencesWizardScreen extends ConsumerStatefulWidget {
  const PreferencesWizardScreen({super.key});

  @override
  ConsumerState<PreferencesWizardScreen> createState() =>
      _PreferencesWizardScreenState();
}

class _PreferencesWizardScreenState
    extends ConsumerState<PreferencesWizardScreen> {
  int _stepIndex = 0;
  bool _alreadyExists = false;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<String?> _selections = List<String?>.filled(5, null);

  static const _steps = [
    (
      title: 'How should AI Mentor explain concepts?',
      options: [
        'Step-by-step',
        'Big-picture first',
        'Concise & direct',
        'Analogy-driven',
      ],
    ),
    (
      title: 'What is your preferred learning style?',
      options: [
        'Visual',
        'Hands-on practice',
        'Reading & notes',
        'Video walkthroughs',
      ],
    ),
    (
      title: 'What teaching pace fits you best?',
      options: ['Relaxed', 'Balanced', 'Fast-paced'],
    ),
    (
      title: 'Which examples help you learn fastest?',
      options: [
        'Real-world projects',
        'Code snippets',
        'Everyday analogies',
        'Interview problems',
      ],
    ),
    (
      title: 'What is your primary focus area?',
      options: [
        'Practical coding',
        'Core theory',
        'Interview preparation',
        'AI & Machine Learning',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final prefs =
          await ref.read(settingsRepositoryProvider).fetchPreferences();
      if (!mounted) return;
      if (prefs != null) {
        _alreadyExists = true;
        _selections[0] = prefs.explanationType;
        _selections[1] = prefs.learningStyle;
        _selections[2] = prefs.teachingPace;
        _selections[3] = prefs.exampleType;
        _selections[4] = prefs.focusArea;
      } else {
        for (var i = 0; i < _steps.length; i++) {
          _selections[i] = _steps[i].options.first;
        }
      }
      setState(() => _isLoading = false);
    } catch (_) {
      for (var i = 0; i < _steps.length; i++) {
        _selections[i] = _steps[i].options.first;
      }
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final model = LearningPreferencesModel(
        explanationType: _selections[0] ?? _steps[0].options.first,
        learningStyle: _selections[1] ?? _steps[1].options.first,
        teachingPace: _selections[2] ?? _steps[2].options.first,
        exampleType: _selections[3] ?? _steps[3].options.first,
        focusArea: _selections[4] ?? _steps[4].options.first,
      );
      await ref.read(settingsRepositoryProvider).savePreferences(
            preferences: model,
            alreadyExists: _alreadyExists,
          );
      await ref.read(localCacheServiceProvider).setPreferencesSkipped(false);
      ref.invalidate(learningPreferencesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Learning preferences saved!')),
      );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final step = _steps[_stepIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning Preferences'),
        actions: [
          TextButton(
            onPressed: () async {
              await ref
                  .read(localCacheServiceProvider)
                  .setPreferencesSkipped(true);
              if (context.mounted) context.pop();
            },
            child: const Text('Skip'),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Step ${_stepIndex + 1} of ${_steps.length}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.brandTeal,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LinearProgressIndicator(
                      value: (_stepIndex + 1) / _steps.length,
                      color: colors.brandTeal,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      step.title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Expanded(
                      child: ListView.separated(
                        itemCount: step.options.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, idx) {
                          final option = step.options[idx];
                          final selected = _selections[_stepIndex] == option;
                          return Card(
                            color: selected
                                ? colors.transcriptHighlight
                                : colors.cardSurface,
                            child: RadioListTile<String>(
                              value: option,
                              groupValue: _selections[_stepIndex],
                              title: Text(option),
                              onChanged: (val) =>
                                  setState(() => _selections[_stepIndex] = val),
                            ),
                          );
                        },
                      ),
                    ),
                    Row(
                      children: [
                        if (_stepIndex > 0) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => setState(() => _stepIndex--),
                              child: const Text('Back'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                        ],
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isSaving
                                ? null
                                : () {
                                    if (_stepIndex < _steps.length - 1) {
                                      setState(() => _stepIndex++);
                                    } else {
                                      _save();
                                    }
                                  },
                            child: Text(
                              _stepIndex < _steps.length - 1
                                  ? 'Next'
                                  : (_isSaving ? 'Saving...' : 'Save Preferences'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
