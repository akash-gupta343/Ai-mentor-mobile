import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';

class PasswordChecklist extends StatelessWidget {
  const PasswordChecklist({
    super.key,
    required this.password,
  });

  final String password;

  @override
  Widget build(BuildContext context) {
    final check = ValidationRules.evaluatePassword(password);
    final colors = context.appColors;
    final metCount = [
      check.minLength,
      check.hasUppercase,
      check.hasLowercase,
      check.hasDigit,
      check.hasSpecialChar,
    ].where((b) => b).length;

    final strengthColor = metCount <= 2
        ? colors.error
        : (metCount <= 4 ? colors.warning : colors.success);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.altSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Password Requirements',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
              ),
              const Spacer(),
              Text(
                '$metCount/5',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: password.isEmpty ? colors.textMuted : strengthColor,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: List.generate(5, (i) {
              final active = i < metCount;
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i == 4 ? 0 : 4),
                  decoration: BoxDecoration(
                    color: active
                        ? strengthColor
                        : colors.border.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RulePill(
                label: 'At least 8 characters',
                satisfied: check.minLength,
              ),
              const SizedBox(height: 6),
              _RulePill(
                label: 'One uppercase letter (A-Z)',
                satisfied: check.hasUppercase,
              ),
              const SizedBox(height: 6),
              _RulePill(
                label: 'One lowercase letter (a-z)',
                satisfied: check.hasLowercase,
              ),
              const SizedBox(height: 6),
              _RulePill(
                label: 'One number (0-9)',
                satisfied: check.hasDigit,
              ),
              const SizedBox(height: 6),
              _RulePill(
                label: r'One special character (!@#$%^&*)',
                satisfied: check.hasSpecialChar,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RulePill extends StatelessWidget {
  const _RulePill({
    required this.label,
    required this.satisfied,
  });

  final String label;
  final bool satisfied;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fg = satisfied ? colors.success : colors.textMuted;
    return Row(
      children: [
        Icon(
          satisfied ? LucideIcons.circleCheck : LucideIcons.circle,
          size: 14,
          color: fg,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: satisfied ? colors.textPrimary : colors.textMuted,
                  fontWeight: satisfied ? FontWeight.w600 : FontWeight.w400,
                ),
          ),
        ),
      ],
    );
  }
}
