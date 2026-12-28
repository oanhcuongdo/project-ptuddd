import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ketnoitinhnguyenvienxemay/core/theme.dart';
import 'package:ketnoitinhnguyenvienxemay/features/admin/data/admin_management_repository.dart';
import 'package:ketnoitinhnguyenvienxemay/features/admin/screens/admin_management_screen.dart';
import 'package:ketnoitinhnguyenvienxemay/features/auth/screens/login_screen.dart';
import 'package:ketnoitinhnguyenvienxemay/models/user.dart';
import 'package:ketnoitinhnguyenvienxemay/models/volunteer_profile.dart';

class _FakeAdminManagementRepository extends AdminManagementRepository {
  String? rejectedVolunteerId;
  String? lastRejectionReason;
  String volunteerStatus = 'pending';

  @override
  Future<AdminManagementSnapshot> load() async {
    return AdminManagementSnapshot(
      users: const [
        UserModel(
          id: 'u-vol-1',
          fullName: 'Hoàng Tùng',
          email: 'vol@test.local',
          phone: '0912345678',
          role: 'volunteer',
          status: 'active',
        ),
      ],
      shops: const [],
      volunteers: [
        VolunteerProfile(
          id: 'vol-1',
          userId: 'u-vol-1',
          phone: '0912345678',
          skills: const ['Vá xe'],
          idCardUrl: 'u-vol-1/id.jpg',
          serviceRadiusKm: 5,
          isAvailable: false,
          status: volunteerStatus,
          rejectionReason: lastRejectionReason,
          completedCount: 0,
        ),
      ],
    );
  }

  @override
  Future<void> changeVolunteerStatus(
    VolunteerProfile volunteer,
    String nextStatus, {
    String? rejectionReason,
  }) async {
    rejectedVolunteerId = volunteer.id;
    volunteerStatus = nextStatus;
    lastRejectionReason = rejectionReason;
  }
}

void main() {
  testWidgets(
    'UC-14: Từ chối hồ sơ tình nguyện viên kiểm tra lý do, đóng hộp thoại và cập nhật an toàn',
    (tester) async {
      final repo = _FakeAdminManagementRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: AdminManagementScreen(initialTabIndex: 1, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Từ chối'));
      await tester.pumpAndSettle();

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      final confirmBtn = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Từ chối'),
      );

      // Lý do ngắn hơn 5 ký tự phải báo lỗi và giữ nguyên hộp thoại.
      await tester.enterText(dialogField, 'mờ');
      await tester.tap(confirmBtn);
      await tester.pump();
      expect(find.text('Vui lòng nhập lý do tối thiểu 5 ký tự'), findsOneWidget);

      await tester.enterText(
        dialogField,
        'Ảnh giấy tờ bị mờ, vui lòng chụp lại rõ nét',
      );
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(repo.rejectedVolunteerId, 'vol-1');
      expect(repo.volunteerStatus, 'rejected');
      expect(
        repo.lastRejectionReason,
        'Ảnh giấy tờ bị mờ, vui lòng chụp lại rõ nét',
      );
      expect(find.textContaining('Lý do từ chối:'), findsOneWidget);
    },
  );

  testWidgets('UC-01: Hộp thoại Quên mật khẩu đóng an toàn sau khi nhập email', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const LoginScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'user@example.com',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hủy'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
  });
}
