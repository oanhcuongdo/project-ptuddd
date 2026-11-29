import 'package:buddytalk/features/chat/presentation/helpers/chat_translate_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatTranslateHelper.extractWords', () {
    test('tach tu tieng Anh bo dau cau, bo trung lap va giu nguyen thu tu', () {
      const sentence = "Hello, friend! Let's practice English: practice every day.";
      final words = ChatTranslateHelper.extractWords(sentence);

      expect(words, [
        'Hello',
        'friend',
        "Let's",
        'practice',
        'English',
        'every',
        'day',
      ]);
    });

    test('tach tung Han tu tieng Trung va tu tieng Anh xen ke', () {
      const sentence = '你好朋友，一起学习 BuddyTalk!';
      final words = ChatTranslateHelper.extractWords(sentence);

      expect(words, ['你', '好', '朋', '友', '一', '起', '学', '习', 'BuddyTalk']);
    });

    test('tra ve danh sach rong khi dau vao rong', () {
      expect(ChatTranslateHelper.extractWords('   '), isEmpty);
    });
  });

  group('ChatTranslateHelper Bilingual Encode/Parse', () {
    test('encodeBilingual va parseBilingual giu nguyen cau chinh va cau phu', () {
      final encoded = ChatTranslateHelper.encodeBilingual(
        primaryText: 'How are you doing today?',
        secondaryText: 'Hôm nay bạn thế nào?',
      );

      final parsed = ChatTranslateHelper.parseBilingual(encoded);
      expect(parsed, isNotNull);
      expect(parsed!.primaryText, 'How are you doing today?');
      expect(parsed.secondaryText, 'Hôm nay bạn thế nào?');
      expect(
        ChatTranslateHelper.plainTextForTranslation(encoded),
        'How are you doing today?',
      );
    });

    test('encodeBilingual tra ve cau thuong neu secondary rong hoac trung primary', () {
      expect(
        ChatTranslateHelper.encodeBilingual(
          primaryText: 'Hello',
          secondaryText: '   ',
        ),
        'Hello',
      );
      expect(
        ChatTranslateHelper.encodeBilingual(
          primaryText: 'Hello',
          secondaryText: 'Hello',
        ),
        'Hello',
      );
      expect(ChatTranslateHelper.parseBilingual('Normal message'), isNull);
    });
  });

  group('ChatTranslateHelper InlineCorrection Encode/Parse', () {
    test('encodeCorrection va parseCorrection day du ghi chu', () {
      final encoded = ChatTranslateHelper.encodeCorrection(
        originalText: 'I go to school yesterday.',
        correctedText: 'I went to school yesterday.',
        note: 'Dùng thì quá khứ đơn với yesterday',
      );

      final parsed = ChatTranslateHelper.parseCorrection(encoded);
      expect(parsed, isNotNull);
      expect(parsed!.originalText, 'I go to school yesterday.');
      expect(parsed.correctedText, 'I went to school yesterday.');
      expect(parsed.hasNote, isTrue);
      expect(parsed.note, 'Dùng thì quá khứ đơn với yesterday');
      expect(
        ChatTranslateHelper.plainTextForTranslation(encoded),
        'I went to school yesterday.',
      );
    });

    test('parseCorrection ho tro truong hop khong co ghi chu', () {
      final encoded = ChatTranslateHelper.encodeCorrection(
        originalText: 'She like music.',
        correctedText: 'She likes music.',
      );

      final parsed = ChatTranslateHelper.parseCorrection(encoded);
      expect(parsed, isNotNull);
      expect(parsed!.hasNote, isFalse);
      expect(ChatTranslateHelper.parseCorrection('Just a normal chat'), isNull);
    });
  });
}
