import 'package:ai_mentor/core/constants/app_constants.dart';
import 'package:ai_mentor/features/learning/models/learning_models.dart';
import 'package:ai_mentor/features/mentor/utils/chat_history_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ValidationRules', () {
    test('enforces all 5 password strength requirements', () {
      final weak = ValidationRules.evaluatePassword('abc');
      expect(weak.isValid, isFalse);
      expect(weak.minLength, isFalse);
      expect(weak.hasUppercase, isFalse);
      expect(weak.hasDigit, isFalse);
      expect(weak.hasSpecialChar, isFalse);

      final strong = ValidationRules.evaluatePassword('Mentor@2026');
      expect(strong.isValid, isTrue);
      expect(ValidationRules.validatePassword('Mentor@2026'), isNull);
    });

    test('validates bio, report description minimum length, and phone digits', () {
      expect(ValidationRules.validateBio(''), isNotNull);
      expect(ValidationRules.validateBio('Aspiring ML Engineer'), isNull);

      expect(ValidationRules.validateReportDescription('Too short'), isNotNull);
      expect(
        ValidationRules.validateReportDescription(
          'Video audio falls out of sync after the third slide.',
        ),
        isNull,
      );

      expect(ValidationRules.validatePhoneOptional('12345'), isNotNull);
      expect(ValidationRules.validatePhoneOptional('+1 (555) 234-5678'), isNull);
    });
  });

  group('ChatHistoryFormatter', () {
    test('drops leading model turns, merges adjacent same-role turns, and trims limits', () {
      final result = ChatHistoryFormatter.normalize([
        const ChatTurn(role: 'model', text: 'Welcome greeting'),
        const ChatTurn(role: 'user', text: 'First question\x00'),
        const ChatTurn(role: 'user', text: 'Follow-up detail'),
        const ChatTurn(role: 'model', text: 'Answer'),
      ]);

      expect(result.length, 2);
      expect(result.first.role, 'user');
      expect(result.first.text, 'First question\n\nFollow-up detail');
      expect(result.last.role, 'model');
      expect(result.last.text, 'Answer');
    });

    test('enforces 10-turn ceiling and 8000 total character budget', () {
      final huge = List.generate(
        16,
        (i) => ChatTurn(
          role: i.isEven ? 'user' : 'model',
          text: List.filled(900, 'a').join(),
        ),
      );

      final result = ChatHistoryFormatter.normalize(huge);
      final totalRunes =
          result.fold<int>(0, (sum, item) => sum + item.text.runes.length);
      expect(result.length <= ChatLimits.maxHistoryTurns, isTrue);
      expect(totalRunes <= ChatLimits.maxTotalHistoryChars, isTrue);
      expect(result.first.role, 'user');
    });
  });

  group('TranscriptCue', () {
    test('builds sequential timed cues across duration', () {
      final cues = TranscriptCue.buildFromText(
        'First sentence here. Second sentence follows. Final conclusion!',
        totalDurationSeconds: 90,
      );

      expect(cues.length, 3);
      expect(cues.first.startSeconds, 0);
      expect(cues.last.endSeconds, closeTo(90, 0.01));
    });
  });
}
