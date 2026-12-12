import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../repositories/settings_repository.dart';

class DocumentationScreen extends ConsumerWidget {
  const DocumentationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(docsChaptersProvider);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Platform Documentation')),
      body: SafeArea(
        child: docsAsync.when(
          loading: () => const SkeletonCardList(itemCount: 4, cardHeight: 110),
          error: (err, _) => ErrorRetryView(
            message: err.toString(),
            onRetry: () => ref.invalidate(docsChaptersProvider),
          ),
          data: (chapters) => ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: chapters.length,
            itemBuilder: (context, idx) {
              final chapter = chapters[idx];
              return Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                child: ExpansionTile(
                  title: Text(
                    chapter.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  children: chapter.sections.map((section) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            section.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ...section.blocks.map((block) {
                            if (block.type == 'list') {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: block.items
                                    .map(
                                      (item) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: Text('• $item'),
                                      ),
                                    )
                                    .toList(),
                              );
                            }
                            if (block.type == 'code' && block.text != null) {
                              return Container(
                                width: double.infinity,
                                margin:
                                    const EdgeInsets.only(top: AppSpacing.sm),
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: colors.altSurface,
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.sm),
                                ),
                                child: SelectableText(
                                  block.text!,
                                  style: AppTypography.codeStyle(
                                    color: colors.textPrimary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(block.text ?? ''),
                            );
                          }),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
