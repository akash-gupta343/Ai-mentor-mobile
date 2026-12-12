import '../../../core/constants/app_constants.dart';

class ChatTurn {
  const ChatTurn({
    required this.role,
    required this.text,
  });

  final String role;
  final String text;

  Map<String, dynamic> toJson() => {
        'role': role,
        'text': text,
      };
}

class ChatHistoryFormatter {
  ChatHistoryFormatter._();

  static String cleanText(String raw) {
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      if (rune == 9 || rune == 10 || (rune >= 32 && rune != 127)) {
        buffer.writeCharCode(rune);
      }
    }
    final trimmed = buffer.toString().trim();
    if (trimmed.isEmpty) return '';

    final runes = trimmed.runes.toList();
    if (runes.length <= ChatLimits.maxTurnLength) {
      return trimmed;
    }
    return String.fromCharCodes(runes.take(ChatLimits.maxTurnLength)).trimRight();
  }

  static List<ChatTurn> normalize(
    List<ChatTurn> history, {
    int maxTurns = ChatLimits.maxHistoryTurns,
    int maxTotalChars = ChatLimits.maxTotalHistoryChars,
  }) {
    final merged = <ChatTurn>[];

    for (final entry in history) {
      if (entry.role != 'user' && entry.role != 'model') continue;
      final cleaned = cleanText(entry.text);
      if (cleaned.isEmpty) continue;

      if (merged.isNotEmpty && merged.last.role == entry.role) {
        final combined = '${merged.last.text}\n\n$cleaned';
        merged[merged.lastIndex] = ChatTurn(
          role: entry.role,
          text: cleanText(combined),
        );
      } else {
        merged.add(ChatTurn(role: entry.role, text: cleaned));
      }
    }

    var window = merged.length > maxTurns
        ? merged.sublist(merged.length - maxTurns)
        : List<ChatTurn>.from(merged);

    while (window.isNotEmpty && window.first.role != 'user') {
      window.removeAt(0);
    }

    int totalChars(List<ChatTurn> list) =>
        list.fold<int>(0, (sum, item) => sum + item.text.runes.length);

    while (window.isNotEmpty && totalChars(window) > maxTotalChars) {
      window.removeAt(0);
      while (window.isNotEmpty && window.first.role != 'user') {
        window.removeAt(0);
      }
    }

    return window;
  }
}

extension<T> on List<T> {
  int get lastIndex => length - 1;
}
