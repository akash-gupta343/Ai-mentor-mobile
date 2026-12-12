class UserSettingsModel {
  const UserSettingsModel({
    this.emailNotifications = true,
    this.pushNotifications = true,
    this.courseUpdates = true,
    this.discussionReplies = true,
    this.twoFactorAuth = false,
    this.loginAlerts = true,
    this.theme = 'system',
    this.language = 'en',
  });

  final bool emailNotifications;
  final bool pushNotifications;
  final bool courseUpdates;
  final bool discussionReplies;
  final bool twoFactorAuth;
  final bool loginAlerts;
  final String theme;
  final String language;

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) {
    final notifications = json['notifications'] is Map
        ? json['notifications'] as Map
        : const {};
    final security =
        json['security'] is Map ? json['security'] as Map : const {};
    final appearance =
        json['appearance'] is Map ? json['appearance'] as Map : const {};

    return UserSettingsModel(
      emailNotifications: (notifications['emailNotifications'] ??
              notifications['email']) !=
          false,
      pushNotifications: (notifications['pushNotifications'] ??
              notifications['push']) !=
          false,
      courseUpdates: notifications['courseUpdates'] != false,
      discussionReplies: notifications['discussionReplies'] != false,
      twoFactorAuth:
          (security['twoFactorAuth'] ?? security['twoFactor']) == true,
      loginAlerts: security['loginAlerts'] != false,
      theme: appearance['theme']?.toString() ?? 'system',
      language: appearance['language']?.toString() ?? 'en',
    );
  }
}

class LearningPreferencesModel {
  const LearningPreferencesModel({
    required this.explanationType,
    required this.learningStyle,
    required this.teachingPace,
    required this.exampleType,
    required this.focusArea,
  });

  final String explanationType;
  final String learningStyle;
  final String teachingPace;
  final String exampleType;
  final String focusArea;

  factory LearningPreferencesModel.fromJson(Map<String, dynamic> json) {
    return LearningPreferencesModel(
      explanationType: json['explanation_type']?.toString() ?? 'Step-by-step',
      learningStyle: json['learning_style']?.toString() ?? 'Visual',
      teachingPace: json['teaching_pace']?.toString() ?? 'Balanced',
      exampleType: json['example_type']?.toString() ?? 'Real-world projects',
      focusArea: json['focus_area']?.toString() ?? 'Practical coding',
    );
  }

  Map<String, dynamic> toJson() => {
        'explanation_type': explanationType,
        'learning_style': learningStyle,
        'teaching_pace': teachingPace,
        'example_type': exampleType,
        'focus_area': focusArea,
      };
}

class DocBlock {
  const DocBlock({
    required this.type,
    this.text,
    this.items = const [],
  });

  final String type;
  final String? text;
  final List<String> items;

  factory DocBlock.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return DocBlock(
      type: json['type']?.toString() ?? 'paragraph',
      text: json['text']?.toString(),
      items: rawItems is List
          ? rawItems.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class DocSection {
  const DocSection({
    required this.id,
    required this.title,
    this.blocks = const [],
  });

  final String id;
  final String title;
  final List<DocBlock> blocks;

  factory DocSection.fromJson(Map<String, dynamic> json) {
    final rawContent = json['content'];
    return DocSection(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      blocks: rawContent is List
          ? rawContent
              .whereType<Map<String, dynamic>>()
              .map(DocBlock.fromJson)
              .toList()
          : const [],
    );
  }
}

class DocChapter {
  const DocChapter({
    required this.id,
    required this.title,
    this.sections = const [],
  });

  final String id;
  final String title;
  final List<DocSection> sections;

  factory DocChapter.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    return DocChapter(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      sections: rawSections is List
          ? rawSections
              .whereType<Map<String, dynamic>>()
              .map(DocSection.fromJson)
              .toList()
          : const [],
    );
  }
}
