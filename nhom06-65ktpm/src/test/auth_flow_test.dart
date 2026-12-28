import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/features/auth/domain/auth_repository.dart';
import 'package:healthylife/features/auth/presentation/auth_gate.dart';

void main() {
  late _TestAuth auth;

  setUp(() => auth = _TestAuth());
  tearDown(() => auth.changes.close());

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: AuthGate(auth: auth)));
    auth.changes.add(null);
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(
    WidgetTester tester,
    String email,
    String password,
  ) async {
    await tester.enterText(find.byType(TextFormField).first, email);
    await tester.enterText(find.byType(TextFormField).last, password);
  }

  testWidgets(
    'invalid form stays local and failed login hides server details',
    (tester) async {
      await openApp(tester);
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Nhập email hợp lệ.'), findsOneWidget);
      expect(find.text('Nhập mật khẩu.'), findsOneWidget);
      expect(auth.emailAttempts, 0);

      auth.failure = AuthFailure.invalidCredentials;
      await fillForm(tester, 'tester@example.com ', ' test password ');
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);
      expect(auth.lastEmail, 'tester@example.com');
      expect(auth.lastPassword, ' test password ');
      expect(find.text('Tài khoản của bạn'), findsNothing);
    },
  );

  testWidgets('session requires the data claim and clears when signed out', (
    tester,
  ) async {
    await openApp(tester);
    await fillForm(tester, 'tester@example.com', 'test-password');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Tài khoản của bạn'), findsOneWidget);
    expect(
      find.textContaining('chưa được cấp quyền sử dụng'),
      findsOneWidget,
    );
    expect(auth.claimRefreshes, 1);

    auth.failure = AuthFailure.sessionExpired;
    await tester.tap(find.text('Kiểm tra lại quyền'));
    await tester.pumpAndSettle();
    expect(find.text('Phiên đã hết hạn. Hãy đăng nhập lại.'), findsOneWidget);
    expect(auth.claimRefreshes, 2);

    auth.failure = null;
    auth.dataAccess = true;
    await tester.tap(find.text('Kiểm tra lại quyền'));
    await tester.pumpAndSettle();
    expect(auth.claimRefreshes, 3);
    expect(find.text('Kiểm tra lại quyền'), findsNothing);
    expect(find.text('Phiên đã hết hạn. Hãy đăng nhập lại.'), findsNothing);
    expect(
      find.text('Tài khoản đã được cấp quyền truy cập dữ liệu.'),
      findsNothing,
    );

    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập vào HealthyLife'), findsOneWidget);
    expect(find.text('tester@example.com'), findsNothing);
  });

  testWidgets(
    'registration rejects short password and uses registration flow',
    (tester) async {
      await openApp(tester);
      await tester.tap(find.text('Tạo tài khoản mới'));
      await tester.pumpAndSettle();
      await fillForm(tester, 'tester@example.com', '12345');
      await tester.tap(find.text('Đăng ký'));
      await tester.pumpAndSettle();
      expect(find.text('Mật khẩu cần ít nhất 6 ký tự.'), findsOneWidget);
      expect(auth.registrations, 0);
      await fillForm(tester, 'tester@example.com', 'valid-password');
      await tester.tap(find.text('Đăng ký'));
      await tester.pumpAndSettle();
      expect(auth.registrations, 1);
      expect(auth.emailAttempts, 0);
      expect(find.text('Tài khoản của bạn'), findsOneWidget);
    },
  );

  testWidgets('password reset accepts email alone and uses neutral feedback', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    expect(auth.resetEmail, isNull);
    await tester.enterText(
      find.byType(TextFormField).first,
      ' tester@example.com ',
    );
    await tester.tap(find.text('Quên mật khẩu?'));
    await tester.pumpAndSettle();
    expect(auth.resetEmail, 'tester@example.com');
    expect(find.textContaining('Nếu email có tài khoản'), findsOneWidget);
    expect(find.text('Nhập mật khẩu.'), findsNothing);
  });

  testWidgets('Google requests are not duplicated and can retry after cancel', (
    tester,
  ) async {
    await openApp(tester);
    final firstAttempt = Completer<void>();
    auth.googlePending = firstAttempt;
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pump();
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Tiếp tục với Google'),
    );
    expect(button.onPressed, isNull);
    expect(auth.googleAttempts, 1);

    firstAttempt.completeError(AuthFailure.googleCanceled);
    await tester.pumpAndSettle();
    expect(find.text('Chưa hoàn tất đăng nhập Google.'), findsOneWidget);

    auth.googlePending = null;
    await tester.tap(find.text('Tiếp tục với Google'));
    await tester.pumpAndSettle();
    expect(auth.googleAttempts, 2);
    expect(find.text('Tài khoản của bạn'), findsOneWidget);
  });

  testWidgets('feature access follows the claim and the current Firebase UID', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          auth: auth,
          habitsPageBuilder: (session) =>
              Scaffold(appBar: AppBar(), body: Text(session.uid)),
          profilePageBuilder: (session) =>
              Scaffold(appBar: AppBar(), body: Text('Hồ sơ ${session.uid}')),
          activityPageBuilder: (session) =>
              Scaffold(appBar: AppBar(), body: Text('Vận động ${session.uid}')),
          nutritionPageBuilder: (session) =>
              Scaffold(appBar: AppBar(), body: Text('Bữa ăn ${session.uid}')),
          plannerPageBuilder: (session) => Scaffold(
            appBar: AppBar(),
            body: Text('Lịch tuần ${session.uid}'),
          ),
          insightsPageBuilder: (session) => Scaffold(
            appBar: AppBar(),
            body: Text('Tổng kết ${session.uid}'),
          ),
        ),
      ),
    );
    auth.changes.add(const AuthSession(uid: 'account-a'));
    await tester.pumpAndSettle();

    Finder navTab(String label) => find.descendant(
      of: find.byKey(const Key('main_bottom_navigation')),
      matching: find.text(label),
    );

    // Chưa có claim -> mọi tab dữ liệu đều bị khóa và không dựng màn hình tính năng.
    expect(find.text('Tài khoản của bạn'), findsOneWidget);
    expect(find.text('Tổng kết account-a'), findsNothing);
    await tester.tap(navTab('Kỷ luật'));
    await tester.pumpAndSettle();
    expect(find.text('account-a'), findsNothing);
    expect(find.text('Lịch tuần account-a'), findsNothing);
    await tester.tap(navTab('Nhật ký'));
    await tester.pumpAndSettle();
    expect(find.text('Vận động account-a'), findsNothing);
    expect(find.text('Bữa ăn account-a'), findsNothing);
    await tester.tap(navTab('Cá nhân'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ account-a'), findsNothing);
    expect(find.text('Hồ sơ & Lịch'), findsNothing);

    // Cấp claim và kiểm tra lại quyền -> mở được toàn bộ các phân hệ theo đúng tab thuần.
    auth.dataAccess = true;
    await tester.tap(find.text('Kiểm tra lại quyền'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hồ sơ & Lịch'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ account-a'), findsOneWidget);

    await tester.tap(navTab('Kỷ luật'));
    await tester.pumpAndSettle();
    expect(find.text('account-a'), findsOneWidget);
    await tester.tap(find.text('Lịch tuần'));
    await tester.pumpAndSettle();
    expect(find.text('Lịch tuần account-a'), findsOneWidget);

    await tester.tap(navTab('Nhật ký'));
    await tester.pumpAndSettle();
    expect(find.text('Vận động account-a'), findsOneWidget);
    await tester.tap(find.text('Bữa ăn'));
    await tester.pumpAndSettle();
    expect(find.text('Bữa ăn account-a'), findsOneWidget);

    await tester.tap(navTab('Tổng quan'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng kết account-a'), findsOneWidget);

    // Đổi tài khoản và thu hồi quyền -> xóa sạch màn hình account-a và khóa lại mọi tab.
    auth.dataAccess = false;
    auth.changes.add(const AuthSession(uid: 'account-b'));
    await tester.pumpAndSettle();
    expect(find.text('Tổng kết account-a'), findsNothing);
    expect(find.text('Tài khoản của bạn'), findsOneWidget);
    await tester.tap(navTab('Kỷ luật'));
    await tester.pumpAndSettle();
    expect(find.text('account-b'), findsNothing);
    expect(find.text('Tài khoản của bạn'), findsOneWidget);
  });
}

class _TestAuth implements AuthRepository {
  final changes = StreamController<AuthSession?>.broadcast();
  AuthFailure? failure;
  Completer<void>? googlePending;
  bool dataAccess = false;
  int emailAttempts = 0;
  int registrations = 0;
  int googleAttempts = 0;
  int claimRefreshes = 0;
  String? lastEmail;
  String? lastPassword;
  String? resetEmail;

  @override
  Stream<AuthSession?> get sessions => changes.stream;

  @override
  Future<void> signInWithEmail(String email, String password) async {
    emailAttempts++;
    lastEmail = email;
    lastPassword = password;
    if (failure case final error?) throw error;
    changes.add(AuthSession(uid: 'test-user', email: email));
  }

  @override
  Future<void> registerWithEmail(String email, String password) async {
    registrations++;
    changes.add(AuthSession(uid: 'test-user', email: email));
  }

  @override
  Future<void> sendPasswordReset(String email) async => resetEmail = email;

  @override
  Future<void> signInWithGoogle() async {
    googleAttempts++;
    await googlePending?.future;
    changes.add(
      const AuthSession(uid: 'google-user', email: 'google@example.com'),
    );
  }

  @override
  Future<void> signOut() async => changes.add(null);

  @override
  Future<void> deleteAccount(String expectedUid) async => changes.add(null);

  @override
  Future<bool> hasDataAccess({bool refresh = false}) async {
    if (refresh) claimRefreshes++;
    if (failure case final error?) throw error;
    return dataAccess;
  }
}
