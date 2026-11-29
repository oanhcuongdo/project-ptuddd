import 'dart:convert';
import 'dart:math';

import 'package:buddytalk/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:buddytalk/features/conversation_topics/data/models/topic_model.dart';
import 'package:buddytalk/features/conversation_topics/data/models/topic_progress_model.dart';
import 'package:buddytalk/features/conversation_topics/data/repositories/topics_repository.dart';
import 'package:buddytalk/features/conversation_topics/data/seed/default_topics_data.dart';
import 'package:buddytalk/features/conversation_topics/presentation/providers/topics_provider.dart';
import 'package:buddytalk/features/conversation_topics/presentation/screens/topic_detail_screen.dart';
import 'package:buddytalk/features/conversation_topics/presentation/screens/topic_role_play_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeTopicsRepository extends TopicsRepository {
  List<TopicModel> stubTopics;
  bool shouldFailToggle = false;
  TopicModel? lastSyncedTopic;
  int setCompletedCalls = 0;

  _FakeTopicsRepository({List<TopicModel>? initialTopics})
      : stubTopics = initialTopics ?? List<TopicModel>.from(DefaultTopicsData.topics);

  @override
  Future<List<TopicModel>> fetchTopics({String? userId}) async {
    return List<TopicModel>.from(stubTopics);
  }

  @override
  Future<void> setTopicCompleted({
    required String userId,
    required String topicId,
    required bool isCompleted,
    TopicModel? topic,
  }) async {
    setCompletedCalls++;
    lastSyncedTopic = topic;
    if (shouldFailToggle) {
      throw Exception('Simulated network error');
    }
  }
}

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

  group('TopicsProvider', () {
    test('filters by CEFR level A1-B2, category and bilingual search query', () async {
      final repo = _FakeTopicsRepository();
      final provider = TopicsProvider(repository: repo);

      await provider.loadTopics(userId: 'user_1');
      expect(provider.totalCount, DefaultTopicsData.topics.length);
      expect(() => provider.allTopics.clear(), throwsUnsupportedError);
      expect(provider.availableCategories.first, 'ALL');

      // Invalid level falls back to ALL
      provider.setLevelFilter('C2');
      expect(provider.selectedLevel, 'ALL');

      // Filter by B2
      provider.setLevelFilter('b2');
      expect(provider.selectedLevel, 'B2');
      expect(provider.filteredTopics, isNotEmpty);
      expect(provider.filteredTopics.every((t) => t.level == 'B2'), isTrue);
      expect(provider.hasActiveFilters, isTrue);

      // Reset and search in Vietnamese / English
      provider.resetFilters();
      expect(provider.hasActiveFilters, isFalse);

      provider.setSearchQuery('cà phê');
      expect(provider.filteredTopics.any((t) => t.id == 'topic_004'), isTrue);

      provider.setSearchQuery('Internship');
      expect(provider.filteredTopics.any((t) => t.id == 'topic_005'), isTrue);

      // Case-insensitive category match
      provider.resetFilters();
      provider.setCategoryFilter('  travel  ');
      expect(provider.filteredTopics.every((t) => t.category == 'Travel'), isTrue);
    });

    test('toggleTopicCompleted syncs topic model and reverts safely on error', () async {
      final repo = _FakeTopicsRepository();
      final provider = TopicsProvider(repository: repo);
      await provider.loadTopics(userId: 'user_1');

      // Successful completion
      final resultOk = await provider.toggleTopicCompleted('topic_001');
      expect(resultOk, isTrue);
      expect(provider.completedCount, 1);
      expect(repo.lastSyncedTopic?.id, 'topic_001');
      expect(provider.findById('topic_001')?.isCompleted, isTrue);

      // Filter incomplete excludes completed topic
      provider.setShowOnlyIncomplete(true);
      expect(provider.filteredTopics.any((t) => t.id == 'topic_001'), isFalse);

      // Failed update reverts state and sets errorMessage
      repo.shouldFailToggle = true;
      final resultFail = await provider.toggleTopicCompleted('topic_001');
      expect(resultFail, isTrue);
      expect(provider.findById('topic_001')?.isCompleted, isTrue);
      expect(provider.errorMessage, isNotNull);

      provider.clearError();
      expect(provider.errorMessage, isNull);
    });
  });

  group('TopicDetailScreen Widget Test', () {
    testWidgets('renders starters, dialogues and toggles Vietnamese translation',
        (tester) async {
      final repo = _FakeTopicsRepository();
      final topicsProvider = TopicsProvider(repository: repo);
      await topicsProvider.loadTopics();
      final sampleTopic = DefaultTopicsData.topics.first;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<TopicsProvider>.value(value: topicsProvider),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: TopicDetailScreen(initialTopic: sampleTopic),
          ),
        ),
      );

      expect(find.text(sampleTopic.title), findsWidgets);
      expect(find.text(sampleTopic.conversationStarters.first.textEn), findsOneWidget);
      expect(find.text(sampleTopic.conversationStarters.first.textVi), findsOneWidget);
      expect(find.text('Đang hiện dịch'), findsOneWidget);

      // Toggle translation off
      await tester.tap(find.byType(ActionChip));
      await tester.pumpAndSettle();

      expect(find.text('Đang ẩn dịch'), findsOneWidget);
      expect(find.text(sampleTopic.conversationStarters.first.textVi), findsNothing);
    });
  });

  group('Random Topic & Role-Play Tests', () {
    test('pickRandomTopic respects level filter and excludes previous topic', () async {
      final repo = _FakeTopicsRepository();
      final provider = TopicsProvider(repository: repo);
      await provider.loadTopics(userId: 'user_1');

      provider.setLevelFilter('B2');
      final firstPick = provider.pickRandomTopic(random: Random(42));
      expect(firstPick, isNotNull);
      expect(firstPick!.level, 'B2');

      final secondPick = provider.pickRandomTopic(
        excludeTopicId: firstPick.id,
        random: Random(42),
      );
      expect(secondPick, isNotNull);
      expect(secondPick!.level, 'B2');
      expect(secondPick.id, isNot(firstPick.id));
    });

    testWidgets('TopicRolePlayScreen hides user turn answer until revealed',
        (tester) async {
      final repo = _FakeTopicsRepository();
      final topicsProvider = TopicsProvider(repository: repo);
      await topicsProvider.loadTopics();
      final sampleTopic = DefaultTopicsData.topics.first;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<TopicsProvider>.value(value: topicsProvider),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: TopicRolePlayScreen(topic: sampleTopic),
          ),
        ),
      );

      // Default user role is B, so turn 1 (speaker A) is visible immediately
      expect(find.text(sampleTopic.sampleDialogues[0].textEn), findsOneWidget);
      expect(find.text('Lượt tiếp theo'), findsOneWidget);

      // Advance to turn 2 (speaker B = user's turn): answer hidden until revealed
      await tester.tap(find.text('Lượt tiếp theo'));
      await tester.pumpAndSettle();

      expect(find.text(sampleTopic.sampleDialogues[1].textEn), findsNothing);
      expect(find.text('Hiện đáp án mẫu'), findsOneWidget);

      // Reveal user's sample answer
      await tester.tap(find.text('Hiện đáp án mẫu'));
      await tester.pumpAndSettle();

      expect(find.text(sampleTopic.sampleDialogues[1].textEn), findsOneWidget);
    });
  });
}

