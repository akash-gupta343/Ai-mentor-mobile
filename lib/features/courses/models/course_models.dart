class CourseSummary {
  const CourseSummary({
    required this.id,
    required this.title,
    required this.category,
    this.categoryColor,
    required this.level,
    this.lessonsText,
    required this.lessonsCount,
    this.priceText,
    required this.priceValue,
    this.currency = 'USD',
    this.rating = 4.8,
    this.studentsText,
    this.studentsCount = 0,
    this.image,
    this.isBookmarked = false,
    this.duration,
  });

  final int id;
  final String title;
  final String category;
  final String? categoryColor;
  final String level;
  final String? lessonsText;
  final int lessonsCount;
  final String? priceText;
  final double priceValue;
  final String currency;
  final double rating;
  final String? studentsText;
  final int studentsCount;
  final String? image;
  final bool isBookmarked;
  final String? duration;

  bool get isFree => priceValue <= 0;

  String get displayPrice {
    if (isFree) return 'Free';
    if (priceText != null && priceText!.trim().isNotEmpty) return priceText!;
    return '$currency ${priceValue.toStringAsFixed(0)}';
  }

  factory CourseSummary.fromJson(Map<String, dynamic> json) {
    final lessonsRaw = json['lessons'];
    return CourseSummary(
      id: _toInt(json['id']),
      title: json['title']?.toString() ?? 'Untitled Course',
      category: json['category']?.toString() ?? 'General',
      categoryColor: json['categoryColor']?.toString(),
      level: json['level']?.toString() ?? 'Beginner',
      lessonsText: lessonsRaw?.toString(),
      lessonsCount: _toInt(json['lessonsCount']),
      priceText: json['price']?.toString(),
      priceValue: _toDouble(json['priceValue']),
      currency: json['currency']?.toString() ?? 'USD',
      rating: _toDouble(json['rating'], fallback: 4.8),
      studentsText: json['students']?.toString(),
      studentsCount: _toInt(json['studentsCount']),
      image: json['image']?.toString(),
      isBookmarked: json['isBookmarked'] == true,
      duration: json['duration']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        if (categoryColor != null) 'categoryColor': categoryColor,
        'level': level,
        if (lessonsText != null) 'lessons': lessonsText,
        'lessonsCount': lessonsCount,
        if (priceText != null) 'price': priceText,
        'priceValue': priceValue,
        'currency': currency,
        'rating': rating,
        if (studentsText != null) 'students': studentsText,
        'studentsCount': studentsCount,
        if (image != null) 'image': image,
        'isBookmarked': isBookmarked,
        if (duration != null) 'duration': duration,
      };
}

class LessonContentModel {
  const LessonContentModel({
    this.introduction,
    this.keyConcepts = const [],
  });

  final String? introduction;
  final List<String> keyConcepts;

  factory LessonContentModel.fromJson(Map<String, dynamic> json) {
    final rawConcepts = json['keyConcepts'];
    final concepts = <String>[];
    if (rawConcepts is List) {
      for (final item in rawConcepts) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty) concepts.add(s);
      }
    } else if (rawConcepts is String && rawConcepts.trim().isNotEmpty) {
      for (final line in rawConcepts.split('\n')) {
        final s = line.trim();
        if (s.isNotEmpty) concepts.add(s);
      }
    }
    return LessonContentModel(
      introduction: json['introduction']?.toString(),
      keyConcepts: concepts,
    );
  }
}

class LessonModel {
  const LessonModel({
    required this.id,
    required this.title,
    this.duration,
    this.completed = false,
    this.type,
    this.youtubeUrl,
    this.videoUrl,
    this.content,
    this.moduleTitle,
  });

  final int id;
  final String title;
  final String? duration;
  final bool completed;
  final String? type;
  final String? youtubeUrl;
  final String? videoUrl;
  final LessonContentModel? content;
  final String? moduleTitle;

  factory LessonModel.fromJson(
    Map<String, dynamic> json, {
    String? moduleTitle,
  }) {
    return LessonModel(
      id: _toInt(json['id']),
      title: json['title']?.toString() ?? 'Lesson',
      duration: json['duration']?.toString(),
      completed: json['completed'] == true,
      type: json['type']?.toString(),
      youtubeUrl: json['youtubeUrl']?.toString(),
      videoUrl: json['videoUrl']?.toString(),
      moduleTitle: moduleTitle ?? json['module']?.toString(),
      content: json['content'] is Map<String, dynamic>
          ? LessonContentModel.fromJson(json['content'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ModuleModel {
  const ModuleModel({
    required this.id,
    required this.title,
    this.lessons = const [],
  });

  final int id;
  final String title;
  final List<LessonModel> lessons;

  factory ModuleModel.fromJson(Map<String, dynamic> json) {
    final title = json['title']?.toString() ?? 'Module';
    final rawLessons = json['lessons'];
    final lessons = <LessonModel>[];
    if (rawLessons is List) {
      for (final item in rawLessons) {
        if (item is Map<String, dynamic>) {
          lessons.add(LessonModel.fromJson(item, moduleTitle: title));
        }
      }
    }
    return ModuleModel(
      id: _toInt(json['id']),
      title: title,
      lessons: lessons,
    );
  }
}

class CourseLearningData {
  const CourseLearningData({
    required this.courseId,
    required this.title,
    this.subtitle,
    this.logo,
    this.progress = 0,
    this.modules = const [],
    this.currentLesson,
  });

  final int courseId;
  final String title;
  final String? subtitle;
  final String? logo;
  final double progress;
  final List<ModuleModel> modules;
  final LessonModel? currentLesson;

  List<LessonModel> get allLessons =>
      modules.expand((m) => m.lessons).toList(growable: false);

  factory CourseLearningData.fromJson(Map<String, dynamic> json) {
    final courseMap =
        json['course'] is Map<String, dynamic> ? json['course'] as Map<String, dynamic> : const <String, dynamic>{};
    final modulesRaw = json['modules'];
    final modules = <ModuleModel>[];
    if (modulesRaw is List) {
      for (final item in modulesRaw) {
        if (item is Map<String, dynamic>) {
          modules.add(ModuleModel.fromJson(item));
        }
      }
    }
    return CourseLearningData(
      courseId: _toInt(courseMap['id']),
      title: courseMap['title']?.toString() ?? 'Course',
      subtitle: courseMap['subtitle']?.toString(),
      logo: courseMap['logo']?.toString(),
      progress: _toDouble(courseMap['progress']),
      modules: modules,
      currentLesson: json['currentLesson'] is Map<String, dynamic>
          ? LessonModel.fromJson(json['currentLesson'] as Map<String, dynamic>)
          : null,
    );
  }
}

class CourseFeedbackItem {
  const CourseFeedbackItem({
    required this.id,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  final String id;
  final String userName;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  factory CourseFeedbackItem.fromJson(Map<String, dynamic> json) {
    final userObj = json['user'];
    final author = userObj is Map
        ? (userObj['name']?.toString() ?? 'Student')
        : (json['userName']?.toString() ?? 'Student');
    return CourseFeedbackItem(
      id: json['id']?.toString() ?? '',
      userName: author,
      rating: _toInt(json['rating'], fallback: 5),
      comment: json['comment']?.toString() ?? json['feedback']?.toString() ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _toDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
