import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:buddytalk/app/layouts/main_layout.dart';
import 'package:buddytalk/app/router/guards/auth_guard.dart';
import 'package:buddytalk/app/router/routes/index.dart';
import 'package:buddytalk/features/auth_profile/data/models/language_model.dart';
import 'package:buddytalk/features/auth_profile/data/models/profile_model.dart';
import 'package:buddytalk/features/auth_profile/data/repositories/auth_repository.dart';
import 'package:buddytalk/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:buddytalk/features/auth_profile/presentation/screens/login_screen.dart';
import 'package:buddytalk/features/chat/data/models/conversation_model.dart';
import 'package:buddytalk/features/chat/data/models/meet_session_model.dart';
import 'package:buddytalk/features/chat/data/models/message_model.dart';
import 'package:buddytalk/features/chat/data/models/online_member_model.dart';
import 'package:buddytalk/features/chat/data/models/room_join_request.dart';
import 'package:buddytalk/features/chat/data/models/room_member_model.dart';
import 'package:buddytalk/features/chat/data/repositories/chat_repository.dart';
import 'package:buddytalk/features/chat/presentation/components/create_room_dialog.dart';
import 'package:buddytalk/features/chat/presentation/components/pending_requests_dialog.dart';
import 'package:buddytalk/features/chat/presentation/components/schedule_meet_dialog.dart';
import 'package:buddytalk/features/chat/presentation/providers/chat_provider.dart';
import 'package:buddytalk/features/conversation_topics/presentation/providers/topics_provider.dart';
import 'package:buddytalk/features/dashboard/data/models/learning_activity_model.dart';
import 'package:buddytalk/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:buddytalk/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:buddytalk/features/notifications/data/models/notification_model.dart';
import 'package:buddytalk/features/notifications/data/repositories/notification_repository.dart';
import 'package:buddytalk/features/notifications/presentation/providers/notification_provider.dart';
import 'package:buddytalk/features/vocab_notebook/presentation/providers/vocab_provider.dart';

class _AuditAuthRepo extends AuthRepository {
  _AuditAuthRepo(this.profile);
  final ProfileModel profile;

  @override
  bool get canRestoreSession => true;

  @override
  Future<ProfileModel?> restoreSession() async => profile;

  @override
  Future<List<LanguageModel>> fetchAllowedLanguages() async => const [
        LanguageModel(
          code: 'vi',
          name: 'Tiếng Việt',
          shortLabel: 'Việt',
          flagCode: 'VN',
          sortOrder: 1,
        ),
        LanguageModel(
          code: 'en',
          name: 'English',
          shortLabel: 'Anh',
          flagCode: 'GB',
          sortOrder: 2,
        ),
      ];
}

class _AuditChatRepo extends ChatRepository {
  final List<ConversationModel> rooms = [
    ConversationModel(
      id: 'room-owner',
      type: 'group',
      name: 'CLB Giao tiếp Tiếng Anh B1',
      description: 'Luyện phản xạ 15 phút mỗi tối qua Video Call',
      level: 'B1',
      targetLang: 'en',
      maxMembers: 20,
      requireApproval: true,
      createdBy: 'u-hung',
      managerName: 'Phạm Văn Hưng',
      memberCount: 3,
      pendingCount: 1,
      isJoined: true,
      membershipStatus: 'approved',
      myRole: 'owner',
      roomStreakCount: 2,
      bestStreak: 5,
      lastChatDate: DateTime.now(),
    ),
    const ConversationModel(
      id: 'room-explore',
      type: 'group',
      name: 'Phòng Luyện Nói Tiếng Nhật',
      description: 'Giao tiếp hàng ngày N4-N3',
      level: 'A2',
      targetLang: 'ja',
      maxMembers: null,
      requireApproval: false,
      createdBy: 'u-other',
      managerName: 'Trịnh Trung Kiên',
      memberCount: 5,
      isJoined: false,
    ),
  ];

  final List<RoomMemberModel> members = [
    const RoomMemberModel(
      userId: 'u-hung',
      displayName: 'Phạm Văn Hưng',
      proficiencyLevel: 'B2',
      role: 'owner',
      streakCount: 2,
    ),
    const RoomMemberModel(
      userId: 'u-kien',
      displayName: 'Trịnh Trung Kiên',
      proficiencyLevel: 'B1',
      role: 'member',
      streakCount: 1,
    ),
  ];

  final List<RoomJoinRequest> pending = [
    RoomJoinRequest(
      userId: 'u-pending',
      displayName: 'Đỗ Việt Tiến',
      proficiencyLevel: 'B1',
      requestedAt: DateTime.now(),
    ),
  ];

  final List<MessageModel> messages = [
    MessageModel(
      id: 'm-1',
      conversationId: 'room-owner',
      senderId: 'u-kien',
      senderName: 'Trịnh Trung Kiên',
      content: 'Hello everyone! Ready for today speaking practice?',
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
    ),
  ];

  MeetSessionModel? activeMeet;

  @override
  bool get isReady => true;

  @override
  Future<List<LanguageModel>> fetchAllowedLanguages() async => const [
        LanguageModel(
          code: 'en',
          name: 'English',
          shortLabel: 'Anh',
          flagCode: 'GB',
          sortOrder: 1,
        ),
        LanguageModel(
          code: 'ja',
          name: 'Tiếng Nhật',
          shortLabel: 'Nhật',
          flagCode: 'JP',
          sortOrder: 2,
        ),
      ];

  @override
  Future<List<OnlineMemberModel>> fetchOnlineMembers({
    required String excludeUserId,
    int limit = 6,
  }) async =>
      const [
        OnlineMemberModel(
          userId: 'u-hung',
          displayName: 'Phạm Văn Hưng',
          targetLang: 'en',
          proficiencyLevel: 'B2',
          streakCount: 2,
          bestStreak: 5,
          topRoomName: 'CLB Giao tiếp Tiếng Anh B1',
        ),
      ];

  @override
  Future<List<ConversationModel>> fetchMyConversations(String userId) async =>
      rooms.where((r) => r.isJoined).toList();

  @override
  Future<List<ConversationModel>> fetchPublicGroupRooms({
    required String userId,
    String? searchQuery,
    String? targetLang,
    String? level,
  }) async =>
      List<ConversationModel>.from(rooms);

  @override
  Future<List<MessageModel>> fetchMessages(
    String conversationId, {
    int limit = 100,
  }) async =>
      List<MessageModel>.from(messages);

  @override
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    String? senderAvatarUrl,
    required String content,
  }) async {
    final msg = MessageModel(
      id: 'm-${messages.length + 1}',
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      content: content,
      createdAt: DateTime.now(),
    );
    messages.add(msg);
    return msg;
  }

  @override
  RealtimeChannel? subscribeToRoomMessages({
    required String conversationId,
    required void Function(MessageModel message) onNewMessage,
  }) =>
      null;

  @override
  RealtimeChannel? subscribeToRoomMeetSessions({
    required String conversationId,
    required void Function() onChanged,
  }) =>
      null;

  @override
  Future<void> unsubscribeChannel(RealtimeChannel? channel) async {}

  @override
  Future<List<RoomMemberModel>> fetchRoomMembers(String conversationId) async =>
      List<RoomMemberModel>.from(members);

  @override
  Future<void> updateMemberRole({
    required String conversationId,
    required String targetUserId,
    required String newRole,
    required String actorId,
    required String roomName,
  }) async {
    for (var i = 0; i < members.length; i++) {
      if (members[i].userId == targetUserId) {
        members[i] = members[i].copyWith(role: newRole);
      }
    }
  }

  @override
  Future<void> updateRoomDescription({
    required String conversationId,
    required String description,
  }) async {}

  @override
  Future<List<RoomJoinRequest>> fetchPendingRequests(
    String conversationId,
  ) async =>
      List<RoomJoinRequest>.from(pending);

  @override
  Future<MeetSessionModel?> fetchActiveMeetSession(
    String conversationId,
  ) async =>
      activeMeet;

  @override
  Future<MeetSessionModel> createMeetSession({
    required String conversationId,
    required String roomName,
    required String hostId,
    required String hostName,
    required String title,
    required DateTime scheduledAt,
    required int minMinutes,
    required bool startImmediately,
  }) async {
    activeMeet = MeetSessionModel(
      id: 'meet-1',
      conversationId: conversationId,
      hostId: hostId,
      hostName: hostName,
      title: title,
      meetRoomCode: 'BuddyTalk-Audit',
      scheduledAt: scheduledAt,
      minMinutes: minMinutes,
      status: startImmediately ? 'live' : 'scheduled',
      createdAt: DateTime.now(),
    );
    return activeMeet!;
  }

  @override
  Future<({int attendedSeconds, bool streakAwarded})> fetchMyMeetAttendance({
    required String sessionId,
    required String userId,
  }) async =>
      (attendedSeconds: 0, streakAwarded: false);

  @override
  Future<void> saveMeetAttendanceProgress({
    required String sessionId,
    required String userId,
    required int attendedSeconds,
    required bool streakAwarded,
  }) async {}

  @override
  Future<List<MeetAttendanceModel>> fetchSessionAttendances(
    String sessionId,
  ) async =>
      [
        MeetAttendanceModel(
          sessionId: sessionId,
          userId: 'u-hung',
          displayName: 'Phạm Văn Hưng',
          attendedSeconds: 65,
          streakAwarded: true,
          updatedAt: DateTime.now(),
        ),
      ];

  @override
  Future<void> leaveRoom({
    required String conversationId,
    required String userId,
  }) async {}
}

class _AuditNotificationRepo extends NotificationRepository {
  @override
  bool get isReady => true;

  @override
  Future<List<NotificationModel>> fetchNotifications(
    String userId, {
    int limit = 30,
  }) async =>
      [
        NotificationModel(
          id: 'n-1',
          userId: userId,
          type: 'room_join_request',
          title: 'Yêu cầu tham gia phòng mới',
          body: 'Đỗ Việt Tiến xin tham gia phòng CLB Giao tiếp Tiếng Anh B1',
          referenceId: 'room-owner',
          isRead: false,
          createdAt: DateTime.now(),
        ),
      ];

  @override
  RealtimeChannel? subscribeToUserNotifications({
    required String userId,
    required void Function(NotificationModel notification) onNewNotification,
  }) =>
      null;

  @override
  Future<void> unsubscribe(RealtimeChannel? channel) async {}
}

class _AuditDashboardRepo extends DashboardRepository {
  @override
  bool get isReady => true;

  @override
  Future<DashboardRawData> fetchLearningActivity(String userId) async {
    final now = DateTime.now();
    return DashboardRawData(
      accountCreatedAt: DateTime(now.year, 1, 1),
      joinedRooms: const [
        RoomActivityStat(
          conversationId: 'room-owner',
          roomName: 'CLB Giao tiếp Tiếng Anh B1',
          targetLang: 'EN',
          levelLabel: 'B1',
          totalMinutes: 20,
          sessionCount: 2,
          currentStreak: 2,
          bestStreak: 5,
          isLitToday: true,
          isAtRisk: false,
        ),
      ],
      records: [
        LearningSessionRecord(
          sessionId: 'meet-1',
          conversationId: 'room-owner',
          roomName: 'CLB Giao tiếp Tiếng Anh B1',
          sessionTitle: 'Luyện nói cùng CLB',
          attendedSeconds: 1200,
          minMinutes: 15,
          streakAwarded: true,
          activityDate: now,
        ),
      ],
    );
  }
}

Widget _buildMobileApp({
  required _AuditChatRepo chatRepo,
  required ProfileModel profile,
  int initialIndex = 0,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(repository: _AuditAuthRepo(profile)),
      ),
      ChangeNotifierProvider<ChatProvider>(
        create: (_) => ChatProvider(repository: chatRepo),
      ),
      ChangeNotifierProvider<NotificationProvider>(
        create: (_) => NotificationProvider(repository: _AuditNotificationRepo()),
      ),
      ChangeNotifierProvider<DashboardProvider>(
        create: (_) => DashboardProvider(repository: _AuditDashboardRepo()),
      ),
      ChangeNotifierProvider<TopicsProvider>(create: (_) => TopicsProvider()),
      ChangeNotifierProvider<VocabProvider>(create: (_) => VocabProvider()),
    ],
    child: MaterialApp(home: AuthGuard(child: MainLayout(initialIndex: initialIndex))),
  );
}

void main() {
  setUpAll(() {
    registerAllRoutes();
  });

  const pixel7Size = Size(412, 915);
  const hungProfile = ProfileModel(
    userId: 'u-hung',
    displayName: 'Phạm Văn Hưng',
    targetLang: 'en',
    proficiencyLevel: 'B2',
    dailyGoalMinutes: 15,
    onboardingCompleted: true,
  );

  testWidgets('1. Màn hình Đăng nhập trên Pixel 7 (412x915) không tràn lỗi', (
    tester,
  ) async {
    tester.view.physicalSize = pixel7Size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(repository: _AuditAuthRepo(hungProfile)),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Tiếp tục với Google'), findsOneWidget);
  });

  testWidgets('2. Dashboard + Header + Thông báo chuông + Drawer trên Pixel 7', (
    tester,
  ) async {
    tester.view.physicalSize = pixel7Size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _buildMobileApp(chatRepo: _AuditChatRepo(), profile: hungProfile),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dashboard học tập'), findsOneWidget);
    expect(find.text('Biểu đồ thời lượng học'), findsOneWidget);

    // Cuộn tới biểu đồ & chuyển 12 tháng
    await tester.ensureVisible(find.text('12 tháng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12 tháng'));
    await tester.pumpAndSettle();
    expect(find.text('T1'), findsOneWidget);

    // Mở chuông thông báo
    await tester.tap(find.byTooltip('Thông báo'));
    await tester.pumpAndSettle();
    expect(find.text('Thông báo'), findsOneWidget);
  });

  testWidgets('3. Phòng học + Mở phòng Chat + Header + Gửi tin + Info Panel + Phân quyền trên Pixel 7', (
    tester,
  ) async {
    tester.view.physicalSize = pixel7Size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final chatRepo = _AuditChatRepo();
    await tester.pumpWidget(
      _buildMobileApp(
        chatRepo: chatRepo,
        profile: hungProfile,
        initialIndex: 1, // Phòng học
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CLB Giao tiếp Tiếng Anh B1'), findsAtLeastNWidgets(1));

    // Bấm vào phòng học
    await tester.ensureVisible(find.text('Vào chat').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vào chat').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vào chat').first);
    await tester.pumpAndSettle();

    // Kiểm tra tin nhắn đã tải & gửi tin mới
    expect(
      find.text('Hello everyone! Ready for today speaking practice?'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, 'Hi from Pixel 7!');
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(find.text('Hi from Pixel 7!'), findsOneWidget);

    // Mở Bảng thông tin phòng (Dialog trên Mobile)
    await tester.tap(find.byTooltip('Thông tin phòng'));
    await tester.pumpAndSettle();
    expect(find.text('Thông tin phòng'), findsOneWidget);
    expect(find.text('Trịnh Trung Kiên'), findsOneWidget);
  });

  testWidgets('4. Hộp thoại Tạo phòng, Duyệt thành viên, Hẹn lịch Meet & Video Call trên Pixel 7', (
    tester,
  ) async {
    tester.view.physicalSize = pixel7Size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final chatRepo = _AuditChatRepo();
    await tester.pumpWidget(
      _buildMobileApp(
        chatRepo: chatRepo,
        profile: hungProfile,
        initialIndex: 1,
      ),
    );
    await tester.pumpAndSettle();

    // Mở hộp thoại Tạo phòng
    final ctx = tester.element(find.byType(MainLayout));
    showDialog<void>(
      context: ctx,
      builder: (_) => const CreateRoomDialog(
        createdBy: 'u-hung',
        managerName: 'Phạm Văn Hưng',
        languages: [
          LanguageModel(
            code: 'en',
            name: 'English',
            shortLabel: 'Anh',
            flagCode: 'GB',
            sortOrder: 1,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tạo phòng học nhóm mới'), findsOneWidget);
    Navigator.of(ctx).pop();
    await tester.pumpAndSettle();

    // Mở hộp thoại Duyệt thành viên
    showDialog<void>(
      context: ctx,
      builder: (_) => PendingRequestsDialog(
        room: chatRepo.rooms.first,
        currentUserId: 'u-hung',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Đỗ Việt Tiến'), findsOneWidget);
    Navigator.of(ctx).pop();
    await tester.pumpAndSettle();

    // Mở hộp thoại Hẹn lịch Meet
    showDialog<void>(
      context: ctx,
      builder: (_) => ScheduleMeetDialog(
        room: chatRepo.rooms.first,
        hostId: 'u-hung',
        hostName: 'Phạm Văn Hưng',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hẹn lịch học Video Call Meet'), findsOneWidget);
    Navigator.of(ctx).pop();
    await tester.pumpAndSettle();
  });

  testWidgets('5. Vào phòng Video Call Meet & Điểm danh cộng chuỗi trên Pixel 7', (
    tester,
  ) async {
    tester.view.physicalSize = pixel7Size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final chatRepo = _AuditChatRepo();
    chatRepo.activeMeet = MeetSessionModel(
      id: 'meet-1',
      conversationId: 'room-owner',
      hostId: 'u-hung',
      hostName: 'Phạm Văn Hưng',
      title: 'Luyện nói tối thứ 7',
      meetRoomCode: 'BuddyTalk-Audit',
      scheduledAt: DateTime.now(),
      minMinutes: 1,
      status: 'live',
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(
      _buildMobileApp(
        chatRepo: chatRepo,
        profile: hungProfile,
        initialIndex: 1,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Vào chat').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vào chat').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Vào Meet').first);
    await tester.pumpAndSettle();

    expect(find.text('Rời buổi học'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(
      find.text('Đã đủ 1 phút • Đã cộng chuỗi phòng!'),
      findsOneWidget,
    );
  });

  testWidgets('6. Tab Hồ sơ trên Pixel 7 không tràn lỗi', (tester) async {
    tester.view.physicalSize = pixel7Size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _buildMobileApp(
        chatRepo: _AuditChatRepo(),
        profile: hungProfile,
        initialIndex: 5, // Hồ sơ
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Phạm Văn Hưng'), findsAtLeastNWidgets(1));
    expect(find.text('Đăng xuất'), findsOneWidget);
  });
}
