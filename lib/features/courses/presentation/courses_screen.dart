import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_models.dart';
import '../providers/courses_provider.dart';

class CourseArtwork extends StatelessWidget {
  const CourseArtwork({
    super.key,
    required this.title,
    this.imageUrl,
    this.height = 140,
    this.borderRadius,
  });

  final String title;
  final String? imageUrl;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final resolved = EnvConfig.resolveMediaUrl(imageUrl);

    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(AppRadii.md),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: resolved != null
            ? CachedNetworkImage(
                imageUrl: resolved,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => _fallback(context, colors),
              )
            : _fallback(context, colors),
      ),
    );
  }

  Widget _fallback(BuildContext context, AppColors colors) {
    return Container(
      decoration: BoxDecoration(gradient: colors.heroGradient),
      padding: const EdgeInsets.all(AppSpacing.md),
      alignment: Alignment.bottomLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.brandTeal.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(
              LucideIcons.bookOpen,
              color: colors.brandTeal,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _onlyEnrolled = false;
  String _selectedCategory = 'All';
  String _selectedLevel = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(coursesCatalogProvider);
    ref.invalidate(myCoursesProvider);
    await ref.read(coursesCatalogProvider.future);
  }

  void _openFilterSheet(List<CourseSummary> courses) {
    final categories = ['All', ...{for (final c in courses) c.category}];
    final levels = ['All', ...{for (final c in courses) c.level}];

    showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final maxSheetHeight = MediaQuery.sizeOf(ctx).height * 0.78;
          final colors = ctx.appColors;
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xs,
                    AppSpacing.xl,
                    AppSpacing.md,
                  ),
                  child: Center(
                    child: SheetTitleHeader(title: 'Filter Courses'),
                  ),
                ),
                const Divider(),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Category',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: categories.map((cat) {
                            final selected = _selectedCategory == cat;
                            return ChoiceChip(
                              label: Text(cat),
                              selected: selected,
                              onSelected: (_) {
                                setSheetState(() => _selectedCategory = cat);
                                setState(() => _selectedCategory = cat);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Level',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: levels.map((lvl) {
                            final selected = _selectedLevel == lvl;
                            return ChoiceChip(
                              label: Text(lvl),
                              selected: selected,
                              onSelected: (_) {
                                setSheetState(() => _selectedLevel = lvl);
                                setState(() => _selectedLevel = lvl);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    color: colors.cardSurface,
                    border: Border(top: BorderSide(color: colors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _selectedCategory = 'All';
                              _selectedLevel = 'All';
                            });
                            Navigator.pop(sheetCtx);
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(coursesCatalogProvider);
    final user = ref.watch(authProvider).user;
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: const Text('Courses'),
        actions: [
          IconButton(
            tooltip: 'Filter courses',
            onPressed: () {
              final items = catalogAsync.valueOrNull ?? const <CourseSummary>[];
              _openFilterSheet(items);
            },
            icon: const Icon(LucideIcons.slidersHorizontal, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Search courses, topics, or skills',
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(LucideIcons.x, size: 16),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      FilterChip(
                        label: const Text('All Courses'),
                        selected: !_onlyEnrolled,
                        onSelected: (_) => setState(() => _onlyEnrolled = false),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilterChip(
                        label: const Text('Enrolled'),
                        selected: _onlyEnrolled,
                        onSelected: (_) => setState(() => _onlyEnrolled = true),
                      ),
                      const Spacer(),
                      if (_selectedCategory != 'All' || _selectedLevel != 'All')
                        TextButton(
                          onPressed: () => setState(() {
                            _selectedCategory = 'All';
                            _selectedLevel = 'All';
                          }),
                          child: const Text('Clear filters'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: catalogAsync.when(
                loading: () => const SkeletonCardList(itemCount: 4, cardHeight: 132),
                error: (err, _) => ErrorRetryView(
                  message: err.toString(),
                  onRetry: () => ref.invalidate(coursesCatalogProvider),
                ),
                data: (courses) {
                  final filtered = courses.where((c) {
                    if (_onlyEnrolled && !(user?.isEnrolledIn(c.id) ?? false)) {
                      return false;
                    }
                    if (_selectedCategory != 'All' &&
                        c.category != _selectedCategory) {
                      return false;
                    }
                    if (_selectedLevel != 'All' && c.level != _selectedLevel) {
                      return false;
                    }
                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      final matchesTitle = c.title.toLowerCase().contains(q);
                      final matchesCat = c.category.toLowerCase().contains(q);
                      if (!matchesTitle && !matchesCat) return false;
                    }
                    return true;
                  }).toList();

                  if (filtered.isEmpty) {
                    return EmptyStateView(
                      icon: LucideIcons.bookOpen,
                      title: _onlyEnrolled
                          ? 'No enrolled courses yet'
                          : 'No matching courses found',
                      subtitle: _onlyEnrolled
                          ? 'Enroll in any course from the catalog to start learning.'
                          : 'Try adjusting your search or filter criteria.',
                      actionLabel: _onlyEnrolled ? 'Browse Catalog' : 'Reset Filters',
                      onAction: () => setState(() {
                        _onlyEnrolled = false;
                        _selectedCategory = 'All';
                        _selectedLevel = 'All';
                        _searchController.clear();
                        _searchQuery = '';
                      }),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView.separated(
                      padding: ScreenInsets.tabListPadding(context),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final course = filtered[index];
                        final enrolled = user?.isEnrolledIn(course.id) ?? false;
                        return _CourseCard(
                          course: course,
                          enrolled: enrolled,
                          onTap: () => context.push('/courses/${course.id}'),
                          onResume: enrolled
                              ? () => context.push('/learning/${course.id}')
                              : null,
                          colors: colors,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.enrolled,
    required this.onTap,
    required this.colors,
    this.onResume,
  });

  final CourseSummary course;
  final bool enrolled;
  final VoidCallback onTap;
  final VoidCallback? onResume;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                CourseArtwork(
                  title: course.title,
                  imageUrl: course.image,
                  height: 150,
                  borderRadius: BorderRadius.zero,
                ),
                Positioned(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.heroNavyStart.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      course.category,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.md,
                  right: AppSpacing.md,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: enrolled ? colors.brandTeal : colors.cardSurface,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      enrolled ? 'Enrolled' : course.displayPrice,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: enrolled ? Colors.white : colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(LucideIcons.layers, size: 14, color: colors.textMuted),
                      const SizedBox(width: 4),
                      Text(
                        '${course.lessonsCount} lessons · ${course.level}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      Icon(LucideIcons.star, size: 14, color: colors.warning),
                      const SizedBox(width: 4),
                      Text(
                        course.rating.toStringAsFixed(1),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  if (onResume != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onResume,
                        icon: const Icon(LucideIcons.play, size: 16),
                        label: const Text('Continue Learning'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
