import 'dart:convert';

import 'package:buddytalk/features/conversation_topics/data/models/topic_model.dart';
import 'package:buddytalk/features/conversation_topics/data/models/topic_progress_model.dart';
import 'package:buddytalk/features/conversation_topics/data/seed/default_topics_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TopicModel', () {
    test('fromMap parses JSONB list maps and normalizes level to uppercase', () {
      final topic = TopicModel.fromMap({
        'id': 'topic_test_1',
        'title': 'Gọi cà phê',
        'title_en': 'Ordering Coffee',
        'level': 'a2',
        'category': 'Food & Drink',
        'estimated_minutes': 12,
        'conversation_starters': [
          {
            'text_en': 'Could I have an iced latte?',
            'text_vi': 'Cho mình một ly latte đá nhé?',
            'tip': 'Lịch sự',
          },
          'What do you recommend?',
        ],
        'sample_dialogues': [
          {
            'speaker': 'A',
            'role': 'Barista',
            'text_en': 'Welcome! What would you like?',
            'text_vi': 'Chào mừng! Bạn muốn gọi gì?',
          },
        ],
      });

      expect(topic.id, 'topic_test_1');
      expect(topic.level, 'A2');
      expect(topic.starterCount, 2);
      expect(topic.dialogueCount, 1);
      expect(topic.hasScript, isTrue);
      expect(topic.conversationStarters[1].textEn, 'What do you recommend?');
      expect(topic.toDatabaseMap()['level'], 'A2');
    });

    test('fromMap decodes JSON-encoded string arrays and handles invalid JSON', () {
      final startersJson = jsonEncode([
        {'en': 'Hello there!', 'vi': 'Xin chào!'},
      ]);
      final topic = TopicModel.fromMap({
        'id': 'topic_test_2',
        'title': 'Chào hỏi',
        'title_en': 'Greetings',
        'level': 'A1',
        'conversation_starters': startersJson,
        'sample_dialogues': 'not-valid-json',
      });

      expect(topic.starterCount, 1);
      expect(topic.conversationStarters.first.textEn, 'Hello there!');
      expect(topic.dialogueCount, 0);
    });
  });

  group('TopicProgressModel', () {
    test('toMap sets completed_at to null when isCompleted is false', () {
      final now = DateTime(2026, 11, 29, 10, 0);
      final incomplete = TopicProgressModel(
        userId: 'user_1',
        topicId: 'topic_001',
        isCompleted: false,
        completedAt: now,
      );
      final completed = incomplete.copyWith(isCompleted: true);

      expect(incomplete.toMap()['completed_at'], isNull);
      expect(completed.toMap()['completed_at'], now.toIso8601String());
    });
  });

  group('DefaultTopicsData', () {
    test('provides curated topics covering all CEFR levels A1 to B2', () {
      expect(DefaultTopicsData.topics.length, greaterThanOrEqualTo(10));

      for (final level in TopicModel.supportedLevels) {
        final levelTopics = DefaultTopicsData.byLevel(level);
        expect(levelTopics, isNotEmpty, reason: 'Missing topics for $level');
        for (final topic in levelTopics) {
          expect(topic.level, level);
          expect(topic.conversationStarters, isNotEmpty);
          expect(topic.sampleDialogues, isNotEmpty);
        }
      }
    });

    test('byLevel returns all topics for ALL or empty input', () {
      expect(
        DefaultTopicsData.byLevel('all').length,
        DefaultTopicsData.topics.length,
      );
      expect(
        DefaultTopicsData.byLevel('').length,
        DefaultTopicsData.topics.length,
      );
    });
  });
}

