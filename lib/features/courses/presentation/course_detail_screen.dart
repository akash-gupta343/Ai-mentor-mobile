import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_models.dart';
import '../providers/courses_provider.dart';
import 'courses_screen.dart';

class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
  });

  final int courseId;

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen>
    with WidgetsBindingObserver {
  bool _isEnrolling = false;
  String? _pendingPaymentId;
  Razorpay? _razorpay;
  CourseSummary? _activeRazorpayCourse;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _razorpay?.clear();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Razorpay _ensureRazorpay() {
    if (_razorpay != null) return _razorpay!;
    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleRazorpaySuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleRazorpayError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
    _razorpay = razorpay;
    return razorpay;
  }

  Future<void> _handleRazorpaySuccess(PaymentSuccessResponse response) async {
    final course = _activeRazorpayCourse;
    _activeRazorpayCourse = null;
    if (course == null || !mounted) return;

    final orderId = response.orderId ?? '';
    final paymentId = response.paymentId ?? '';
    final signature = response.signature ?? '';

    if (orderId.isEmpty || paymentId.isEmpty || signature.isEmpty) {
      setState(() => _isEnrolling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment details were incomplete. Please contact support.'),
        ),
      );
      return;
    }

    try {
      await ref.read(coursesRepositoryProvider).verifyRazorpayPayment(
            orderId: orderId,
            paymentId: paymentId,
            signature: signature,
            courseId: course.id,
            courseTitle: course.title,
          );
      await ref.read(authProvider.notifier).refreshProfile();
      ref.invalidate(myCoursesProvider);
      ref.invalidate(courseLearningDataProvider(course.id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment confirmed! Course unlocked.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment verification failed.')),
      );
    } finally {
      if (mounted) setState(() => _isEnrolling = false);
    }
  }

  void _handleRazorpayError(PaymentFailureResponse response) {
    _activeRazorpayCourse = null;
    if (!mounted) return;
    setState(() => _isEnrolling = false);
    final msg = (response.message ?? '').trim().isNotEmpty
        ? response.message!.trim()
        : 'Payment was cancelled or failed.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<String?> _choosePaymentGateway(CourseSummary course) {
    final colors = context.appColors;
    return showAppBottomSheet<String>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xs,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetTitleHeader(
                title: 'Select Payment Method',
                subtitle: '${course.title} · ${course.displayPrice}',
              ),
              const SizedBox(height: AppSpacing.md),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.actionBlue.withValues(alpha: 0.12),
                  child: Icon(
                    LucideIcons.smartphone,
                    size: 18,
                    color: colors.actionBlue,
                  ),
                ),
                title: const Text('Pay with Razorpay'),
                subtitle: const Text('UPI, Cards, NetBanking & Wallets'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => Navigator.pop(sheetCtx, 'razorpay'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.brandTeal.withValues(alpha: 0.12),
                  child: Icon(
                    LucideIcons.creditCard,
                    size: 18,
                    color: colors.brandTeal,
                  ),
                ),
                title: const Text('Pay with Stripe'),
                subtitle: const Text('International cards via secure browser'),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => Navigator.pop(sheetCtx, 'stripe'),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetCtx),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingPaymentId != null) {
      _verifyPendingPayment(_pendingPaymentId!);
    }
  }

  Future<void> _verifyPendingPayment(String paymentId) async {
    try {
      final status = await ref
          .read(coursesRepositoryProvider)
          .fetchPaymentStatus(paymentId);
      if (status == 'success') {
        _pendingPaymentId = null;
        await ref.read(authProvider.notifier).refreshProfile();
        ref.invalidate(myCoursesProvider);
        ref.invalidate(courseLearningDataProvider(widget.courseId));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment confirmed! Course unlocked.')),
        );
      }
    } catch (_) {}
  }

  Future<void> _handleEnroll(CourseSummary course) async {
    final repo = ref.read(coursesRepositoryProvider);

    if (course.isFree) {
      setState(() => _isEnrolling = true);
      try {
        await repo.purchaseFreeCourse(
          courseId: course.id,
          courseTitle: course.title,
        );
        await ref.read(authProvider.notifier).refreshProfile();
        ref.invalidate(myCoursesProvider);
        ref.invalidate(courseLearningDataProvider(course.id));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enrolled successfully!')),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to complete enrollment.')),
        );
      } finally {
        if (mounted) setState(() => _isEnrolling = false);
      }
      return;
    }

    final gateway = await _choosePaymentGateway(course);
    if (gateway == null || !mounted) return;

    setState(() => _isEnrolling = true);
    final key = 'mobile-${course.id}-${DateTime.now().millisecondsSinceEpoch}';

    try {
      if (gateway == 'razorpay') {
        if (EnvConfig.razorpayKeyId.isEmpty) {
          throw const ApiException(
            code: 'RAZORPAY_UNCONFIGURED',
            message:
                'Razorpay key is not configured (set RAZORPAY_KEY_ID via --dart-define).',
          );
        }
        final order = await repo.createRazorpayOrder(
          courseId: course.id,
          idempotencyKey: key,
        );
        if (order.orderId.isEmpty) {
          throw const ApiException(
            code: 'CHECKOUT_UNAVAILABLE',
            message: 'Razorpay order ID was not returned by the server.',
          );
        }
        final user = ref.read(authProvider).user;
        _activeRazorpayCourse = course;
        final razorpay = _ensureRazorpay();
        razorpay.open({
          'key': EnvConfig.razorpayKeyId,
          'amount': order.amount,
          'currency': order.currency,
          'order_id': order.orderId,
          'name': AppMeta.appName,
          'description': course.title,
          'prefill': {
            if ((user?.email ?? '').isNotEmpty) 'email': user!.email,
            if ((user?.displayName ?? '').isNotEmpty)
              'name': user!.displayName,
          },
          'retry': {'enabled': true, 'max_count': 2},
        });
        return;
      }

      final session = await repo.createStripeCheckout(
        courseId: course.id,
        idempotencyKey: key,
      );
      if (session.url.isEmpty) {
        throw const ApiException(
          code: 'CHECKOUT_UNAVAILABLE',
          message: 'Checkout URL was not returned by the server.',
        );
      }
      _pendingPaymentId = session.paymentId;
      final uri = Uri.parse(session.url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (mounted) setState(() => _isEnrolling = false);
    } on ApiException catch (e) {
      _activeRazorpayCourse = null;
      if (!mounted) return;
      setState(() => _isEnrolling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      _activeRazorpayCourse = null;
      if (!mounted) return;
      setState(() => _isEnrolling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to start checkout.')),
      );
    }
  }

  Future<void> _confirmUnenrollSheet(CourseSummary course) async {
    final confirmed = await showAppBottomSheet<bool>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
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
              const Center(
                child: SheetTitleHeader(title: 'Remove Course?'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Remove "${course.title}" from your enrolled courses?',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.appColors.textMuted,
                    ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetCtx, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.appColors.error,
                      ),
                      onPressed: () => Navigator.pop(sheetCtx, true),
                      child: const Text('Remove'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(coursesRepositoryProvider).removeCourse(course.id);
      await ref.read(authProvider.notifier).refreshProfile();
      ref.invalidate(myCoursesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Course removed from your library.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _showFeedbackSheet() async {
    final commentController = TextEditingController();
    var rating = 5;

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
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
              const Center(
                child: SheetTitleHeader(title: 'Rate this Course'),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (idx) {
                  final star = idx + 1;
                  return IconButton(
                    onPressed: () => setSheetState(() => rating = star),
                    icon: Icon(
                      LucideIcons.star,
                      color: star <= rating
                          ? context.appColors.warning
                          : context.appColors.textMuted,
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: commentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Share your thoughts',
                  alignLabelWithHint: true,
                ),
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
                      onPressed: () async {
                        final text = commentController.text.trim();
                        if (text.isEmpty) return;
                        Navigator.pop(sheetCtx);
                        try {
                          await ref
                              .read(coursesRepositoryProvider)
                              .submitCourseFeedback(
                                courseId: widget.courseId,
                                rating: rating,
                                comment: text,
                              );
                          ref.invalidate(courseFeedbackProvider(widget.courseId));
                        } on ApiException catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                      },
                      child: const Text('Submit Review'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    commentController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courseAsync = ref.watch(courseDetailProvider(widget.courseId));
    final feedbackAsync = ref.watch(courseFeedbackProvider(widget.courseId));
    final user = ref.watch(authProvider).user;
    final enrolled = user?.isEnrolledIn(widget.courseId) ?? false;
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Course Overview')),
      body: SafeArea(
        child: courseAsync.when(
          loading: () => const SkeletonCardList(itemCount: 3, cardHeight: 120),
          error: (err, _) => ErrorRetryView(
            message: err.toString(),
            onRetry: () => ref.invalidate(courseDetailProvider(widget.courseId)),
          ),
          data: (course) {
            final canLearn = enrolled || course.isFree;
            final learningAsync = canLearn
                ? ref.watch(courseLearningDataProvider(course.id))
                : null;

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(courseDetailProvider(widget.courseId));
                ref.invalidate(courseFeedbackProvider(widget.courseId));
                if (canLearn) {
                  ref.invalidate(courseLearningDataProvider(widget.courseId));
                }
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  CourseArtwork(
                    title: course.title,
                    imageUrl: course.image,
                    height: 196,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Chip(label: Text(course.category)),
                      Chip(label: Text(course.level)),
                      Chip(label: Text('${course.lessonsCount} Lessons')),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    course.title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(LucideIcons.star, size: 16, color: colors.warning),
                      const SizedBox(width: 4),
                      Text(
                        '${course.rating.toStringAsFixed(1)} rating · ${course.studentsCount} learners',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colors.textMuted,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (enrolled) ...[
                    ElevatedButton.icon(
                      onPressed: () => context.push('/learning/${course.id}'),
                      icon: const Icon(LucideIcons.play, size: 18),
                      label: const Text('Continue Learning'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: () => _confirmUnenrollSheet(course),
                      icon: Icon(
                        LucideIcons.logOut,
                        size: 16,
                        color: colors.error,
                      ),
                      label: Text(
                        'Remove Course',
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  ] else
                    ElevatedButton.icon(
                      onPressed: _isEnrolling ? null : () => _handleEnroll(course),
                      icon: const Icon(LucideIcons.sparkles, size: 18),
                      label: Text(
                        _isEnrolling
                            ? 'Processing...'
                            : (course.isFree
                                ? 'Enroll for Free'
                                : 'Enroll Now · ${course.displayPrice}'),
                      ),
                    ),
                  if (learningAsync != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Course Syllabus',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    learningAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => const Text('Syllabus unavailable offline.'),
                      data: (data) => Column(
                        children: data.modules.map((module) {
                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: ExpansionTile(
                              title: Text(
                                module.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              subtitle: Text('${module.lessons.length} lessons'),
                              children: module.lessons.map((lesson) {
                                return ListTile(
                                  leading: Icon(
                                    lesson.completed
                                        ? LucideIcons.circleCheck
                                        : LucideIcons.circlePlay,
                                    size: 18,
                                    color: lesson.completed
                                        ? colors.success
                                        : colors.brandTeal,
                                  ),
                                  title: Text(lesson.title),
                                  subtitle: lesson.duration != null
                                      ? Text(lesson.duration!)
                                      : null,
                                  onTap: enrolled
                                      ? () => context.push(
                                            '/learning/${course.id}?lessonId=${lesson.id}',
                                          )
                                      : null,
                                );
                              }).toList(),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Learner Reviews',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (enrolled)
                        TextButton.icon(
                          onPressed: _showFeedbackSheet,
                          icon: const Icon(LucideIcons.messageSquarePlus, size: 16),
                          label: const Text('Add Review'),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  feedbackAsync.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => Text(
                      'Reviews could not be loaded.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    data: (reviews) {
                      if (reviews.isEmpty) {
                        return Text(
                          'No reviews yet. Be the first to leave feedback.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: colors.textMuted,
                              ),
                        );
                      }
                      return Column(
                        children: reviews.map((review) {
                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        review.userName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Row(
                                        children: [
                                          Icon(
                                            LucideIcons.star,
                                            size: 14,
                                            color: colors.warning,
                                          ),
                                          const SizedBox(width: 4),
                                          Text('${review.rating}'),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    review.comment,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
