import 'package:buddytalk/features/chat/presentation/components/inline_correction_bubble.dart';
import 'package:buddytalk/features/chat/presentation/components/message_translation_footer.dart';
import 'package:buddytalk/features/chat/presentation/helpers/chat_translate_helper.dart';
import 'package:buddytalk/features/chat_online/models/translation_result.dart';
import 'package:buddytalk/features/vocab_notebook/data/models/vocab_entry_model.dart';
import 'package:buddytalk/features/vocab_notebook/presentation/components/vocab_word_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VocabWordCard Widget Test', () {
    testWidgets('hien thi day du thong tin the tu vung va goi dung callback', (
      tester,
    ) async {
      var toggled = false;
      var edited = false;
      var deleted = false;

      final entry = VocabEntryModel(
        id: 'v1',
        userId: 'u1',
        word: 'perseverance',
        translatedMeaning: 'sự kiên trì',
        sourceLang: 'en',
        targetLang: 'vi',
        exampleSentence: 'Perseverance leads to fluency.',
        isMastered: false,
        createdAt: DateTime(2026, 11, 28),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VocabWordCard(
              entry: entry,
              onToggleMastered: () => toggled = true,
              onEdit: () => edited = true,
              onDelete: () => deleted = true,
            ),
          ),
        ),
      );

      expect(find.text('perseverance'), findsOneWidget);
      expect(find.text('sự kiên trì'), findsOneWidget);
      expect(find.text('EN → VI'), findsOneWidget);
      expect(find.text('Đang học'), findsOneWidget);
      expect(find.text('"Perseverance leads to fluency."'), findsOneWidget);

      await tester.tap(find.text('Đánh dấu đã thuộc'));
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      expect(toggled, isTrue);
      expect(edited, isTrue);
      expect(deleted, isTrue);
    });
  });

  group('InlineCorrectionBubble Widget Test', () {
    testWidgets('hien thi cau sai, cau sua chuan va ghi chu', (tester) async {
      const data = InlineCorrectionData(
        originalText: 'I go yesterday',
        correctedText: 'I went yesterday',
        note: 'Dùng thì quá khứ đơn',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InlineCorrectionBubble(data: data, isMine: false),
          ),
        ),
      );

      expect(find.text('Gợi ý sửa câu'), findsOneWidget);
      expect(find.text('I go yesterday'), findsOneWidget);
      expect(find.text('I went yesterday'), findsOneWidget);
      expect(find.text('Ghi chú: Dùng thì quá khứ đơn'), findsOneWidget);
    });
  });

  group('MessageTranslationFooter Widget Test', () {
    testWidgets('hien thi trang thai dang dich, ban dich va nut Tach tu', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MessageTranslationFooter(isTranslating: true),
          ),
        ),
      );
      expect(find.text('Đang dịch câu chat...'), findsOneWidget);

      var picked = false;
      final successResult = TranslationResult.success(
        originalText: 'Good morning',
        translatedText: 'Chào buổi sáng',
        sourceLanguage: 'en',
        targetLanguage: 'vi',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MessageTranslationFooter(
              result: successResult,
              onPickWords: () => picked = true,
            ),
          ),
        ),
      );

      expect(find.text('EN → VI'), findsOneWidget);
      expect(find.text('Chào buổi sáng'), findsOneWidget);
      await tester.tap(find.text('Tách từ & Lưu'));
      expect(picked, isTrue);
    });
  });
}
