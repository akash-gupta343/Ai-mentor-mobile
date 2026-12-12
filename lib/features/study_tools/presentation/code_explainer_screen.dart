import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/system_bars.dart';
import '../models/study_tools_models.dart';
import '../repositories/study_tools_repository.dart';

class CodeExplainerScreen extends ConsumerStatefulWidget {
  const CodeExplainerScreen({super.key});

  @override
  ConsumerState<CodeExplainerScreen> createState() =>
      _CodeExplainerScreenState();
}

class _CodeExplainerScreenState extends ConsumerState<CodeExplainerScreen> {
  final _codeController = TextEditingController();
  String _language = 'python';
  String _mode = 'explain';
  bool _isAnalyzing = false;
  String? _errorMessage;
  CodeExplanationResult? _result;

  static const List<String> _languages = [
    'python',
    'javascript',
    'java',
    'cpp',
    'c',
  ];

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _errorMessage = 'Please paste some code to analyze.');
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await ref.read(studyToolsRepositoryProvider).explainCode(
            code: code,
            language: _language,
            mode: _mode,
          );
      if (!mounted) return;
      setState(() {
        _result = result;
        _isAnalyzing = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _errorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Code Explainer')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                Expanded(
                  child: BottomSheetPickerField<String>(
                    label: 'Language',
                    value: _language,
                    options: _languages
                        .map(
                          (lang) => SheetPickerOption(
                            value: lang,
                            label: lang.toUpperCase(),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _language = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'explain',
                  label: Text('Explain'),
                  icon: Icon(LucideIcons.bookOpen, size: 16),
                ),
                ButtonSegment(
                  value: 'debug',
                  label: Text('Debug'),
                  icon: Icon(LucideIcons.bug, size: 16),
                ),
                ButtonSegment(
                  value: 'optimize',
                  label: Text('Optimize'),
                  icon: Icon(LucideIcons.zap, size: 16),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (set) {
                setState(() => _mode = set.first);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _codeController,
              maxLines: 8,
              maxLength: ValidationRules.maxCodeLength,
              style: AppTypography.codeStyle(color: colors.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Source Code',
                hintText: 'Paste code here...',
                alignLabelWithHint: true,
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMessage!,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            ElevatedButton.icon(
              onPressed: _isAnalyzing ? null : _analyze,
              icon: const Icon(LucideIcons.sparkles, size: 18),
              label: Text(_isAnalyzing ? 'Analyzing Code...' : 'Run Analysis'),
            ),
            if (_result != null) ...[
              const SizedBox(height: AppSpacing.xl),
              if (_result!.summary != null)
                _ResultCard(
                  title: 'Summary',
                  body: _result!.summary!,
                ),
              if (_result!.explanation != null)
                _ResultCard(
                  title: 'Explanation',
                  body: _result!.explanation!,
                ),
              if (_result!.lineByLine.isNotEmpty)
                _ResultCard(
                  title: 'Step-by-Step',
                  body: _result!.lineByLine.map((s) => '• $s').join('\n\n'),
                ),
              if (_result!.issues.isNotEmpty)
                _ResultCard(
                  title: 'Issues Found',
                  body: _result!.issues.map((s) => '• $s').join('\n'),
                ),
              if (_result!.optimizedCode != null &&
                  _result!.optimizedCode!.isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Suggested Code',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            IconButton(
                              tooltip: 'Copy code',
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _result!.optimizedCode!),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Copied to clipboard')),
                                );
                              },
                              icon: const Icon(LucideIcons.copy, size: 16),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SelectableText(
                          _result!.optimizedCode!,
                          style: AppTypography.codeStyle(
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            SelectableText(body, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
