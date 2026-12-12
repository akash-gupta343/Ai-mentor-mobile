class AppMeta {
  AppMeta._();

  static const String appName = 'AI Mentor';
  static const String versionLabel = 'v0.1';
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadii {
  AppRadii._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

class ChatLimits {
  ChatLimits._();

  static const int maxMessageLength = 1000;
  static const int maxHistoryTurns = 10;
  static const int maxTurnLength = 2000;
  static const int maxTotalHistoryChars = 8000;
}

class UploadLimits {
  UploadLimits._();

  static const int maxAvatarBytes = 2 * 1024 * 1024;
  static const List<String> allowedImageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
}

class PasswordRuleCheck {
  const PasswordRuleCheck({
    required this.minLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialChar,
  });

  final bool minLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecialChar;

  bool get isValid =>
      minLength && hasUppercase && hasLowercase && hasDigit && hasSpecialChar;
}

class ValidationRules {
  ValidationRules._();

  static final RegExp _emailRegex = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
  );
  static final RegExp _upperRegex = RegExp(r'[A-Z]');
  static final RegExp _lowerRegex = RegExp(r'[a-z]');
  static final RegExp _digitRegex = RegExp(r'[0-9]');
  static final RegExp _specialRegex = RegExp(r'[!@#$%^&*(),.?":{}|<>]');

  static const int maxBioLength = 500;
  static const int maxPostLength = 2000;
  static const int maxReplyLength = 1000;
  static const int maxCodeLength = 20000;
  static const int minReportDescriptionLength = 20;
  static const int maxReportDescriptionLength = 5000;
  static const int minPhoneDigits = 10;

  static PasswordRuleCheck evaluatePassword(String password) {
    return PasswordRuleCheck(
      minLength: password.length >= 8,
      hasUppercase: _upperRegex.hasMatch(password),
      hasLowercase: _lowerRegex.hasMatch(password),
      hasDigit: _digitRegex.hasMatch(password),
      hasSpecialChar: _specialRegex.hasMatch(password),
    );
  }

  static String? validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  static String? validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (!evaluatePassword(text).isValid) {
      return 'Password must meet all security requirements';
    }
    return null;
  }

  static String? validateBio(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Bio is required';
    if (trimmed.length > maxBioLength) {
      return 'Bio must be $maxBioLength characters or fewer';
    }
    return null;
  }

  static String? validatePhoneOptional(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length < minPhoneDigits) {
      return 'Phone number must contain at least $minPhoneDigits digits';
    }
    return null;
  }

  static String? validateReportDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Description is required';
    if (trimmed.length < minReportDescriptionLength) {
      return 'Please provide at least $minReportDescriptionLength characters';
    }
    if (trimmed.length > maxReportDescriptionLength) {
      return 'Description must be $maxReportDescriptionLength characters or fewer';
    }
    return null;
  }
}
