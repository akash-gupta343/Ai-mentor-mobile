import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/progress_models.dart';
import '../providers/progress_provider.dart';

class CertificatesScreen extends ConsumerStatefulWidget {
  const CertificatesScreen({super.key});

  @override
  ConsumerState<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends ConsumerState<CertificatesScreen> {
  int? _downloadingCourseId;

  Future<void> _downloadAndShare(CertificateCourseItem item) async {
    final accountName = ref.read(authProvider).user?.displayName ?? '';
    final nameController = TextEditingController(text: accountName);

    final confirmedName = await showAppBottomSheet<String>(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SheetTitleHeader(
                title: 'Certificate Name Verification',
                subtitle:
                    'Confirm the name to print on your certificate for "${item.courseTitle}".',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(sheetCtx, nameController.text.trim()),
                    child: const Text('Generate PDF'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    nameController.dispose();

    if (confirmedName == null || confirmedName.isEmpty) return;

    setState(() => _downloadingCourseId = item.courseId);
    try {
      final bytes =
          await ref.read(progressRepositoryProvider).downloadCertificatePdf(
                courseId: item.courseId,
                enteredName: confirmedName,
              );
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Certificate_${item.courseId}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'AI Mentor Certificate: ${item.courseTitle}',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _downloadingCourseId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final certsAsync = ref.watch(certificatesProvider);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Certificates')),
      body: SafeArea(
        child: certsAsync.when(
          loading: () => const SkeletonCardList(itemCount: 3, cardHeight: 120),
          error: (err, _) => ErrorRetryView(
            message: err.toString(),
            onRetry: () => ref.invalidate(certificatesProvider),
          ),
          data: (overview) {
            if (overview.courses.isEmpty) {
              return EmptyStateView(
                icon: LucideIcons.award,
                title: 'No course certificates yet',
                subtitle:
                    'Enroll in a course and complete all lessons to unlock verified PDF certificates.',
                actionLabel: 'Browse Courses',
                onAction: () => context.go('/courses'),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(certificatesProvider);
                await ref.read(certificatesProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatColumn('Enrolled', '${overview.totalEnrolled}'),
                          _StatColumn(
                              'Earned', '${overview.certificatesEarned}'),
                          _StatColumn('In Progress', '${overview.inProgress}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ...overview.courses.map((course) {
                    final downloading = _downloadingCourseId == course.courseId;
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  course.isCompleted
                                      ? LucideIcons.award
                                      : LucideIcons.hourglass,
                                  color: course.isCompleted
                                      ? colors.success
                                      : colors.brandTeal,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    course.courseTitle,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '${course.completedLessons} of ${course.totalLessons} lessons completed',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            LinearProgressIndicator(
                              value: course.ratio,
                              color: course.isCompleted
                                  ? colors.success
                                  : colors.brandTeal,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (course.isCompleted)
                              ElevatedButton.icon(
                                onPressed: downloading
                                    ? null
                                    : () => _downloadAndShare(course),
                                icon: const Icon(LucideIcons.download, size: 18),
                                label: Text(
                                  downloading
                                      ? 'Preparing PDF...'
                                      : 'Download / Share Certificate PDF',
                                ),
                              )
                            else
                              OutlinedButton(
                                onPressed: () =>
                                    context.push('/learning/${course.courseId}'),
                                child: const Text('Resume Course to Unlock'),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
