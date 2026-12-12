import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stitch_widgets.dart';
import '../../../../core/widgets/system_bars.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.errorMessage,
    this.footer,
    this.topAction,
    this.eyebrow,
    this.useUptoLogo = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final String? errorMessage;
  final Widget? footer;
  final Widget? topAction;
  final String? eyebrow;
  final bool useUptoLogo;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final navPadding = ScreenInsets.navigationBarHeight(context);
    final isGesture = ScreenInsets.isGestureNavigation(context);

    return Scaffold(
      backgroundColor: colors.cardSurface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    isGesture ? AppSpacing.md : AppSpacing.lg,
                    AppSpacing.xl,
                    isGesture
                        ? AppSpacing.sm
                        : AppSpacing.lg + (navPadding > 0 ? 0 : AppSpacing.sm),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: useUptoLogo
                                        ? const _UptoWordmarkLogo()
                                        : const BrandMark(
                                            size: 36,
                                            showLabel: true,
                                          ),
                                  ),
                                  if (topAction != null) topAction!,
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              if (eyebrow != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.brandTeal
                                        .withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.pill),
                                  ),
                                  child: Text(
                                    eyebrow!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colors.brandTeal,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              Text(
                                title,
                                style: Theme.of(context)
                                    .textTheme
                                    .displaySmall
                                    ?.copyWith(height: 1.15),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                subtitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(color: colors.textMuted),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xl,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (errorMessage != null &&
                                    errorMessage!.isNotEmpty) ...[
                                  Container(
                                    padding:
                                        const EdgeInsets.all(AppSpacing.md),
                                    decoration: BoxDecoration(
                                      color:
                                          colors.error.withValues(alpha: 0.08),
                                      borderRadius:
                                          BorderRadius.circular(AppRadii.md),
                                      border: Border.all(
                                        color:
                                            colors.error.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 1),
                                          child: Icon(
                                            LucideIcons.circleAlert,
                                            size: 18,
                                            color: colors.error,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            errorMessage!,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: colors.error,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                ],
                                child,
                              ],
                            ),
                          ),
                          footer ?? const SizedBox.shrink(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _UptoWordmarkLogo extends StatelessWidget {
  const _UptoWordmarkLogo();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'assets/images/upto.png',
          height: 18,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 6),
        Text(
          AppMeta.appName,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1.08,
                color: colors.textPrimary,
              ),
        ),
      ],
    );
  }
}
