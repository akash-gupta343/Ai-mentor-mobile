class FlashcardItem {
  const FlashcardItem({
    required this.id,
    required this.front,
    required this.back,
    this.hint,
    this.mastered = false,
  });

  final String id;
  final String front;
  final String back;
  final String? hint;
  final bool mastered;

  FlashcardItem copyWith({bool? mastered}) {
    return FlashcardItem(
      id: id,
      front: front,
      back: back,
      hint: hint,
      mastered: mastered ?? this.mastered,
    );
  }

  factory FlashcardItem.fromJson(Map<String, dynamic> json) {
    return FlashcardItem(
      id: json['id']?.toString() ?? '',
      front: json['front']?.toString() ?? '',
      back: json['back']?.toString() ?? '',
      hint: json['hint']?.toString(),
      mastered: json['mastered'] == true,
    );
  }
}

class FlashcardDeck {
  const FlashcardDeck({
    required this.id,
    required this.courseId,
    required this.lessonId,
    required this.cards,
  });

  final String id;
  final int courseId;
  final int lessonId;
  final List<FlashcardItem> cards;

  int get masteredCount => cards.where((c) => c.mastered).length;

  factory FlashcardDeck.fromJson(Map<String, dynamic> json) {
    final rawCards = json['cards'];
    final cards = <FlashcardItem>[];
    if (rawCards is List) {
      for (final item in rawCards) {
        if (item is Map<String, dynamic>) {
          cards.add(FlashcardItem.fromJson(item));
        }
      }
    }
    return FlashcardDeck(
      id: json['id']?.toString() ?? '',
      courseId: (json['courseId'] as num?)?.toInt() ?? 0,
      lessonId: (json['lessonId'] as num?)?.toInt() ?? 0,
      cards: cards,
    );
  }
}

class CodeExplanationResult {
  const CodeExplanationResult({
    this.summary,
    this.explanation,
    this.lineByLine = const [],
    this.issues = const [],
    this.optimizedCode,
    this.rawMap = const {},
  });

  final String? summary;
  final String? explanation;
  final List<String> lineByLine;
  final List<String> issues;
  final String? optimizedCode;
  final Map<String, dynamic> rawMap;

  factory CodeExplanationResult.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList();
      }
      if (raw is String && raw.trim().isNotEmpty) {
        return raw.split('\n').where((s) => s.trim().isNotEmpty).toList();
      }
      return const [];
    }

    return CodeExplanationResult(
      summary: json['summary']?.toString() ?? json['overview']?.toString(),
      explanation: json['explanation']?.toString(),
      lineByLine: parseStringList(
        json['line_by_line'] ?? json['lineByLine'] ?? json['steps'],
      ),
      issues: parseStringList(json['issues'] ?? json['bugs'] ?? json['warnings']),
      optimizedCode:
          json['optimized_code']?.toString() ?? json['optimizedCode']?.toString(),
      rawMap: json,
    );
  }
}

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
  final String? explanation;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions.map((e) => e.toString()).toList()
        : const <String>[];
    return QuizQuestion(
      question: json['question']?.toString() ?? '',
      options: options,
      correctIndex: (json['correct_index'] as num?)?.toInt() ??
          (json['correctIndex'] as num?)?.toInt() ??
          0,
      explanation: json['explanation']?.toString(),
    );
  }
}
