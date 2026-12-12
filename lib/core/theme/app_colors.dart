import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brandTeal,
    required this.actionBlue,
    required this.actionBluePressed,
    required this.heroStart,
    required this.heroMid,
    required this.heroEnd,
    required this.scaffoldCanvas,
    required this.cardSurface,
    required this.altSurface,
    required this.inputSurface,
    required this.textPrimary,
    required this.textMuted,
    required this.border,
    required this.transcriptHighlight,
    required this.success,
    required this.warning,
    required this.streak,
    required this.error,
  });

  final Color brandTeal;
  final Color actionBlue;
  final Color actionBluePressed;
  final Color heroStart;
  final Color heroMid;
  final Color heroEnd;
  final Color scaffoldCanvas;
  final Color cardSurface;
  final Color altSurface;
  final Color inputSurface;
  final Color textPrimary;
  final Color textMuted;
  final Color border;
  final Color transcriptHighlight;
  final Color success;
  final Color warning;
  final Color streak;
  final Color error;

  static const Color heroNavyStart = Color(0xFF07162F);
  static const Color heroNavyMid = Color(0xFF0C2046);
  static const Color heroNavyEnd = Color(0xFF163568);

  static const AppColors light = AppColors(
    brandTeal: Color(0xFF00BEA5),
    actionBlue: Color(0xFF3867D6),
    actionBluePressed: Color(0xFF315BC0),
    heroStart: heroNavyStart,
    heroMid: heroNavyMid,
    heroEnd: heroNavyEnd,
    scaffoldCanvas: Color(0xFFF9FAFB),
    cardSurface: Color(0xFFFFFFFF),
    altSurface: Color(0xFFF3F4F6),
    inputSurface: Color(0xFFF9FAFB),
    textPrimary: Color(0xFF111827),
    textMuted: Color(0xFF6B7280),
    border: Color(0xFFE5E7EB),
    transcriptHighlight: Color(0xFFEFF6FF),
    success: Color(0xFF28A745),
    warning: Color(0xFFFFC107),
    streak: Color(0xFFFF9B4A),
    error: Color(0xFFEF4444),
  );

  static const AppColors dark = AppColors(
    brandTeal: Color(0xFF00BEA5),
    actionBlue: Color(0xFF3979F6),
    actionBluePressed: Color(0xFF2868E4),
    heroStart: heroNavyStart,
    heroMid: heroNavyMid,
    heroEnd: heroNavyEnd,
    scaffoldCanvas: Color(0xFF18181B),
    cardSurface: Color(0xFF27272A),
    altSurface: Color(0xFF1A1A1A),
    inputSurface: Color(0xFF18181B),
    textPrimary: Color(0xFFFFFFFF),
    textMuted: Color(0xFFA1A1AA),
    border: Color(0xFF3F3F46),
    transcriptHighlight: Color(0xFF162456),
    success: Color(0xFF28A745),
    warning: Color(0xFFFFC107),
    streak: Color(0xFFFF9B4A),
    error: Color(0xFFEF4444),
  );

  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [heroStart, heroMid, heroEnd],
      );

  @override
  AppColors copyWith({
    Color? brandTeal,
    Color? actionBlue,
    Color? actionBluePressed,
    Color? heroStart,
    Color? heroMid,
    Color? heroEnd,
    Color? scaffoldCanvas,
    Color? cardSurface,
    Color? altSurface,
    Color? inputSurface,
    Color? textPrimary,
    Color? textMuted,
    Color? border,
    Color? transcriptHighlight,
    Color? success,
    Color? warning,
    Color? streak,
    Color? error,
  }) {
    return AppColors(
      brandTeal: brandTeal ?? this.brandTeal,
      actionBlue: actionBlue ?? this.actionBlue,
      actionBluePressed: actionBluePressed ?? this.actionBluePressed,
      heroStart: heroStart ?? this.heroStart,
      heroMid: heroMid ?? this.heroMid,
      heroEnd: heroEnd ?? this.heroEnd,
      scaffoldCanvas: scaffoldCanvas ?? this.scaffoldCanvas,
      cardSurface: cardSurface ?? this.cardSurface,
      altSurface: altSurface ?? this.altSurface,
      inputSurface: inputSurface ?? this.inputSurface,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      transcriptHighlight: transcriptHighlight ?? this.transcriptHighlight,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      streak: streak ?? this.streak,
      error: error ?? this.error,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      brandTeal: Color.lerp(brandTeal, other.brandTeal, t)!,
      actionBlue: Color.lerp(actionBlue, other.actionBlue, t)!,
      actionBluePressed:
          Color.lerp(actionBluePressed, other.actionBluePressed, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroMid: Color.lerp(heroMid, other.heroMid, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      scaffoldCanvas: Color.lerp(scaffoldCanvas, other.scaffoldCanvas, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      altSurface: Color.lerp(altSurface, other.altSurface, t)!,
      inputSurface: Color.lerp(inputSurface, other.inputSurface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      transcriptHighlight:
          Color.lerp(transcriptHighlight, other.transcriptHighlight, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      streak: Color.lerp(streak, other.streak, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
