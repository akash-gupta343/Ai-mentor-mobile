import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

class ScreenInsets {
  ScreenInsets._();

  static double statusBarHeight(BuildContext context) =>
      MediaQuery.viewPaddingOf(context).top;

  static double navigationBarHeight(BuildContext context) =>
      MediaQuery.viewPaddingOf(context).bottom;

  static double keyboardHeight(BuildContext context) =>
      MediaQuery.viewInsetsOf(context).bottom;

  static bool isGestureNavigation(BuildContext context) {
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    if (bottomPadding <= 0) return false;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return true;
    }
    final gestureInsets = MediaQuery.systemGestureInsetsOf(context);
    return gestureInsets.left > 0 ||
        gestureInsets.right > 0 ||
        bottomPadding < 40;
  }

  static double sheetBottomPadding(
    BuildContext context, {
    double extra = AppSpacing.md,
  }) {
    final viewBottom = navigationBarHeight(context);
    if (viewBottom <= 0) return extra;
    if (isGestureNavigation(context)) {
      return math.min(viewBottom, 14.0) + AppSpacing.xs;
    }
    return viewBottom;
  }

  static EdgeInsets listPadding(
    BuildContext context, {
    double horizontal = 16,
    double top = 16,
    double? bottomExtra,
  }) {
    final isGesture = isGestureNavigation(context);
    final unconsumedBottom = MediaQuery.paddingOf(context).bottom;
    final resolvedExtra = bottomExtra ?? (isGesture ? 12 : 16);
    final bottomPadding = unconsumedBottom <= 0
        ? resolvedExtra
        : (isGesture
            ? math.min(unconsumedBottom, 14.0) + resolvedExtra
            : unconsumedBottom + resolvedExtra);
    return EdgeInsets.fromLTRB(
      horizontal,
      top,
      horizontal,
      bottomPadding,
    );
  }

  static EdgeInsets tabListPadding(BuildContext context) {
    final isGesture = isGestureNavigation(context);
    return EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.lg,
      isGesture ? AppSpacing.sm : AppSpacing.lg,
    );
  }

  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }
}

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  final outerNavPadding = MediaQuery.viewPaddingOf(context).bottom;
  final outerIsGesture = ScreenInsets.isGestureNavigation(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    builder: (sheetCtx) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetCtx).bottom;
      final sheetNavPadding = MediaQuery.viewPaddingOf(sheetCtx).bottom;
      final rawNavPadding = math.max(outerNavPadding, sheetNavPadding);
      final isGesture =
          outerIsGesture || ScreenInsets.isGestureNavigation(sheetCtx);
      final navPadding =
          isGesture ? math.min(rawNavPadding, 14.0) : rawNavPadding;

      final content = Padding(
        padding: EdgeInsets.only(bottom: math.max(bottomInset, navPadding)),
        child: builder(sheetCtx),
      );
      if (!isGesture) return content;
      return MediaQuery.removePadding(
        context: sheetCtx,
        removeBottom: true,
        child: content,
      );
    },
  );
}

class SheetTitleHeader extends StatelessWidget {
  const SheetTitleHeader({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

class SheetPickerOption<T> {
  const SheetPickerOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

class BottomSheetPickerField<T> extends StatelessWidget {
  const BottomSheetPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.prefixIcon,
  });

  final String label;
  final T value;
  final List<SheetPickerOption<T>> options;
  final ValueChanged<T> onChanged;
  final IconData? prefixIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final selectedOption = options.where((o) => o.value == value).firstOrNull;
    final displayText = selectedOption?.label ?? value.toString();

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.md),
      onTap: () => _openPicker(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18) : null,
          suffixIcon: Icon(
            LucideIcons.chevronDown,
            size: 18,
            color: colors.textMuted,
          ),
        ),
        child: Text(
          displayText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    final colors = context.appColors;
    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.65,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xs,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Center(
                child: SheetTitleHeader(title: label),
              ),
            ),
            const Divider(),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (_, idx) {
                  final opt = options[idx];
                  final selected = opt.value == value;
                  return ListTile(
                    title: Text(opt.label),
                    subtitle: opt.subtitle != null ? Text(opt.subtitle!) : null,
                    trailing: selected
                        ? Icon(LucideIcons.check, color: colors.brandTeal, size: 18)
                        : null,
                    selected: selected,
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      onChanged(opt.value);
                    },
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
