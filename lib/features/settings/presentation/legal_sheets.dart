import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/system_bars.dart';

class LegalSheets {
  LegalSheets._();

  static Future<void> showPrivacyPolicy(BuildContext context) {
    return _showLegalSheet(
      context: context,
      title: 'Privacy Policy',
      icon: LucideIcons.shieldCheck,
      updatedLabel: '${AppMeta.appName} ${AppMeta.versionLabel}',
      sections: const [
        (
          heading: '1. Information We Collect',
          body:
              'We collect the account information you provide (name, email, bio, and optional profile photo), course enrollments, lesson watch progress, flashcards, community posts, and learning preferences.',
        ),
        (
          heading: '2. How We Use Your Data',
          body:
              'Your data is used strictly to deliver personalized AI Mentor tutoring, sync progress across sessions, generate requested AI voiceover lessons and certificates, and secure your account.',
        ),
        (
          heading: '3. Storage & Security',
          body:
              'Authentication tokens are stored in encrypted device storage (Keychain on iOS / EncryptedSharedPreferences on Android) and transmitted over authenticated API requests.',
        ),
        (
          heading: '4. Your Controls & Deletion',
          body:
              'You can update or delete your profile photo, change learning preferences, or permanently delete your account and associated learning records at any time from Settings.',
        ),
      ],
    );
  }

  static Future<void> showTermsAndConditions(BuildContext context) {
    return _showLegalSheet(
      context: context,
      title: 'Terms & Conditions',
      icon: LucideIcons.fileText,
      updatedLabel: '${AppMeta.appName} ${AppMeta.versionLabel}',
      sections: const [
        (
          heading: '1. Account & Eligibility',
          body:
              'You are responsible for maintaining the confidentiality of your sign-in credentials and for activity under your AI Mentor account.',
        ),
        (
          heading: '2. Course Access & Certificates',
          body:
              'Enrolled free and purchased courses grant personal, non-transferable learning access. Course completion certificates reflect your recorded progress.',
        ),
        (
          heading: '3. AI Mentor & Generated Media',
          body:
              'AI Mentor responses, code explanations, flashcards, and generated video lessons are educational aids. Always review code and guidance before using them in production.',
        ),
        (
          heading: '4. Community Standards',
          body:
              'Keep discussions respectful and constructive. Abusive posts or spam may be reported and moderated under platform community guidelines.',
        ),
      ],
    );
  }

  static Future<void> _showLegalSheet({
    required BuildContext context,
    required String title,
    required IconData icon,
    required String updatedLabel,
    required List<({String heading, String body})> sections,
  }) {
    final colors = context.appColors;
    final outerNavPadding = MediaQuery.viewPaddingOf(context).bottom;
    final outerIsGesture = ScreenInsets.isGestureNavigation(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) {
        final sheetNavPadding = MediaQuery.viewPaddingOf(sheetCtx).bottom;
        final rawNavPadding = math.max(outerNavPadding, sheetNavPadding);
        final isGesture =
            outerIsGesture || ScreenInsets.isGestureNavigation(sheetCtx);
        final navPadding =
            isGesture ? math.min(rawNavPadding, 14.0) : rawNavPadding;
        final footerBottomPadding =
            isGesture ? AppSpacing.sm + navPadding : AppSpacing.lg + navPadding;
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xs,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                child: Center(
                  child: SheetTitleHeader(
                    title: title,
                    subtitle: updatedLabel,
                  ),
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  itemCount: sections.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.lg),
                  itemBuilder: (_, idx) {
                    final section = sections[idx];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.heading,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          section.body,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: colors.textMuted,
                                  ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  footerBottomPadding,
                ),
                decoration: BoxDecoration(
                  color: colors.cardSurface,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    child: const Text('Understood'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class LegalLinksRow extends StatelessWidget {
  const LegalLinksRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colors.actionBlue,
          fontWeight: FontWeight.w600,
        );

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          onTap: () => LegalSheets.showPrivacyPolicy(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Text('Privacy Policy', style: style),
          ),
        ),
        Text('·', style: Theme.of(context).textTheme.bodySmall),
        InkWell(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          onTap: () => LegalSheets.showTermsAndConditions(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Text('Terms & Conditions', style: style),
          ),
        ),
      ],
    );
  }
}
