import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/models/course_models.dart';
import '../../courses/presentation/courses_screen.dart';
import '../../mentor/presentation/ai_mentor_chat_screen.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../progress/models/progress_models.dart';
import '../providers/dashboard_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final dashboardAsync = ref.watch(dashboardProvider);
    final unreadCount =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: GestureDetector(
          onTap: () => context.push('/settings'),
          child: Row(
            children: [
              AppAvatar(
                name: user?.displayName ?? 'Learner',
                imageUrl: user?.avatarUrl,
                radius: 19,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, ${user?.firstName.isNotEmpty == true ? user!.firstName : (user?.displayName ?? 'Learner')}',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Ready to learn today?',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.push('/notifications'),
                icon: const Icon(LucideIcons.bell, size: 22),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.error,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(LucideIcons.settings, size: 22),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: dashboardAsync.when(
          loading: () => const SkeletonCardList(itemCount: 4, cardHeight: 120),
          error: (err, _) => ErrorRetryView(
            message: err.toString(),
            onRetry: () => ref.invalidate(dashboardProvider),
          ),
          data: (snapshot) {
            final continueCourse = _resolveContinueCourse(user, snapshot);

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(dashboardProvider);
                await ref.read(dashboardProvider.future);
              },
              child: ListView(
                padding: ScreenInsets.tabListPadding(context),
                children: [
                  _HeroCard(
                    streakDays: snapshot.analytics.daysStudied,
                    continueCourse: continueCourse,
                    onContinue: () {
                      if (continueCourse != null) {
                        context.push('/learning/${continueCourse.id}');
                      } else {
                        context.go('/courses');
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _StatsGrid(
                    enrolledCount: snapshot.myCourses.length,
                    completedCount: snapshot.certificates.completed,
                    hoursLearned: snapshot.analytics.totalHours,
                    certificatesCount: snapshot.certificates.certificatesEarned,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _QuickActionsSection(
                    onOpenMentor: () => AiMentorBottomSheet.show(context),
                    onOpenCodeExplainer: () => context.push('/code-explainer'),
                    onOpenWatched: () => context.push('/watched-videos'),
                    onOpenCertificates: () => context.push('/certificates'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _WeeklyActivityCard(sessions: snapshot.analytics.studySessions),
                  const SizedBox(height: AppSpacing.lg),
                  _TodaysPlanCard(
                    tasks: snapshot.tasks,
                    onManagePlan: () => context.go('/analytics'),
                  ),
                  if (snapshot.catalog.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recommended Courses',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        TextButton(
                          onPressed: () => context.go('/courses'),
                          child: const Text('See all'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 218,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: snapshot.catalog.take(6).length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final course = snapshot.catalog[index];
                          return SizedBox(
                            width: 240,
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () =>
                                    context.push('/courses/${course.id}'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CourseArtwork(
                                      title: course.title,
                                      imageUrl: course.image,
                                      height: 112,
                                      borderRadius: BorderRadius.zero,
                                    ),
                                    Padding(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.md),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            course.category,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: colors.brandTeal,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            course.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  CourseSummary? _resolveContinueCourse(dynamic user, DashboardSnapshot snapshot) {
    if (snapshot.myCourses.isNotEmpty) {
      return snapshot.myCourses.first;
    }
    if (snapshot.catalog.isNotEmpty) {
      return snapshot.catalog.first;
    }
    return null;
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.streakDays,
    required this.continueCourse,
    required this.onContinue,
  });

  final int streakDays;
  final CourseSummary? continueCourse;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: colors.heroGradient,
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.flame, size: 15, color: colors.streak),
                const SizedBox(width: 6),
                Text(
                  '$streakDays study day${streakDays == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            continueCourse != null
                ? continueCourse!.title
                : 'Build Momentum with AI Mentor',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            continueCourse != null
                ? '${continueCourse!.lessonsCount} lessons · ${continueCourse!.level}'
                : 'Explore guided courses with AI voiceovers, flashcards, and code walkthroughs.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.brandTeal,
              foregroundColor: AppColors.heroNavyStart,
            ),
            onPressed: onContinue,
            icon: const Icon(LucideIcons.play, size: 18),
            label: Text(
              continueCourse != null ? 'Continue Learning' : 'Explore Courses',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.enrolledCount,
    required this.completedCount,
    required this.hoursLearned,
    required this.certificatesCount,
  });

  final int enrolledCount;
  final int completedCount;
  final double hoursLearned;
  final int certificatesCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = [
      (
        label: 'Enrolled',
        value: '$enrolledCount',
        icon: LucideIcons.bookOpen,
        color: colors.actionBlue,
      ),
      (
        label: 'Completed',
        value: '$completedCount',
        icon: LucideIcons.circleCheck,
        color: colors.success,
      ),
      (
        label: 'Hours Learned',
        value: hoursLearned.toStringAsFixed(1),
        icon: LucideIcons.clock,
        color: colors.brandTeal,
      ),
      (
        label: 'Certificates',
        value: '$certificatesCount',
        icon: LucideIcons.award,
        color: colors.streak,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 1.75,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(item.icon, size: 16, color: item.color),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.label,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                Text(
                  item.value,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({
    required this.onOpenMentor,
    required this.onOpenCodeExplainer,
    required this.onOpenWatched,
    required this.onOpenCertificates,
  });

  final VoidCallback onOpenMentor;
  final VoidCallback onOpenCodeExplainer;
  final VoidCallback onOpenWatched;
  final VoidCallback onOpenCertificates;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (label: 'Ask Mentor', icon: LucideIcons.sparkles, onTap: onOpenMentor),
      (label: 'Explain Code', icon: LucideIcons.code2, onTap: onOpenCodeExplainer),
      (label: 'Watched', icon: LucideIcons.history, onTap: onOpenWatched),
      (label: 'Certificates', icon: LucideIcons.award, onTap: onOpenCertificates),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: actions.map((item) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: item == actions.last ? 0 : AppSpacing.sm,
                ),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.xs,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            item.icon,
                            size: 20,
                            color: context.appColors.brandTeal,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _WeeklyActivityCard extends StatelessWidget {
  const _WeeklyActivityCard({required this.sessions});

  final List<StudySessionPoint> sessions;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final now = DateTime.now();
    final dailyTotals = List<double>.filled(7, 0);

    for (final session in sessions) {
      final diff = DateTime(now.year, now.month, now.day)
          .difference(
            DateTime(session.date.year, session.date.month, session.date.day),
          )
          .inDays;
      if (diff >= 0 && diff < 7) {
        dailyTotals[6 - diff] += session.hours;
      }
    }

    final maxHours = dailyTotals.reduce((a, b) => a > b ? a : b);
    final maxY = maxHours < 2 ? 2.0 : (maxHours + 1).ceilToDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Study Hours',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (v, _) => Text(
                          '${v.toInt()}h',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, _) {
                          final day =
                              now.subtract(Duration(days: 6 - value.toInt()));
                          const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              labels[day.weekday - 1],
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(7, (idx) {
                    return BarChartGroupData(
                      x: idx,
                      barRods: [
                        BarChartRodData(
                          toY: dailyTotals[idx],
                          width: 18,
                          color: colors.brandTeal,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodaysPlanCard extends StatelessWidget {
  const _TodaysPlanCard({
    required this.tasks,
    required this.onManagePlan,
  });

  final List<CalendarTaskModel> tasks;
  final VoidCallback onManagePlan;

  @override
  Widget build(BuildContext context) {
    final upcoming = tasks.take(3).toList();
    final colors = context.appColors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today's Study Plan",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: onManagePlan,
                  child: const Text('Planner'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (upcoming.isEmpty)
              Text(
                'No scheduled tasks yet. Add study goals from the Progress Planner.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textMuted,
                    ),
              )
            else
              ...upcoming.map((task) {
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    task.status == 'Completed'
                        ? LucideIcons.circleCheck
                        : LucideIcons.circleDot,
                    size: 18,
                    color: task.status == 'Completed'
                        ? colors.success
                        : colors.brandTeal,
                  ),
                  title: Text(task.text),
                  subtitle: Text('${task.date} · ${task.status}'),
                );
              }),
          ],
        ),
      ),
    );
  }
}
