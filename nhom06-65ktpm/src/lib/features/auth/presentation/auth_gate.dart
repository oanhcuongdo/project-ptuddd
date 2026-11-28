import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/privacy_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../domain/auth_repository.dart';
import 'auth_feedback.dart';
import 'sign_in_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.auth,
    this.habitsPageBuilder,
    this.sleepPageBuilder,
    this.nutritionPageBuilder,
    this.profilePageBuilder,
    this.plannerPageBuilder,
    this.insightsPageBuilder,
    this.activityPageBuilder,
    this.privacyServiceBuilder,
    this.notificationsPageBuilder,
    this.onSessionAuthorized,
    this.onBeforeSignOut,
    this.onAccountChanged,
  });

  final AuthRepository auth;
  final Widget Function(AuthSession)? habitsPageBuilder;
  final Widget Function(AuthSession)? sleepPageBuilder;
  final Widget Function(AuthSession)? nutritionPageBuilder;
  final Widget Function(AuthSession)? profilePageBuilder;
  final Widget Function(AuthSession)? plannerPageBuilder;
  final Widget Function(AuthSession)? insightsPageBuilder;
  final Widget Function(AuthSession)? activityPageBuilder;
  final PrivacyService Function(AuthSession)? privacyServiceBuilder;
  final Widget Function(AuthSession)? notificationsPageBuilder;

  /// Hook kích hoạt điều phối toàn app khi phiên đã xác minh claim `role: authenticated`
  /// (ví dụ đăng ký FCM token, retry thu hồi token cũ và khôi phục lịch nhắc sau boot).
  final Future<void> Function(String ownerUid)? onSessionAuthorized;

  /// Hook dọn tài nguyên tài khoản trước khi đăng xuất (ví dụ hủy nhắc lịch cục bộ và `device_tokens`).
  final Future<void> Function(String ownerUid)? onBeforeSignOut;

  /// Hook xử lý khi phiên Firebase đổi tài khoản hoặc đăng xuất từ bên ngoài.
  final Future<void> Function(String? previousUid, String? nextUid)?
  onAccountChanged;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Stream<AuthSession?> _sessions = widget.auth.sessions;
  String? _lastObservedUid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthSession?>(
      stream: _sessions,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconBadge(
                    icon: Icons.eco_rounded,
                    size: 54,
                    iconSize: 28,
                    radius: 16,
                  ),
                  SizedBox(height: 14),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: AppSurfaceCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIconBadge(
                          icon: Icons.lock_clock_outlined,
                          color: AppColors.danger,
                          background: AppColors.dangerSoft,
                          size: 48,
                          iconSize: 24,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Không thể đọc phiên đăng nhập.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () =>
                              setState(() => _sessions = widget.auth.sessions),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final session = snapshot.data;
        final nextUid = session?.uid;
        if (nextUid != _lastObservedUid) {
          final previousUid = _lastObservedUid;
          _lastObservedUid = nextUid;
          if (previousUid != null) {
            widget.onAccountChanged?.call(previousUid, nextUid);
          }
        }
        return session == null
            ? SignInPage(auth: widget.auth)
            : _SessionNavigator(
                key: ValueKey(session.uid),
                auth: widget.auth,
                session: session,
                habitsPageBuilder: widget.habitsPageBuilder,
                sleepPageBuilder: widget.sleepPageBuilder,
                nutritionPageBuilder: widget.nutritionPageBuilder,
                profilePageBuilder: widget.profilePageBuilder,
                plannerPageBuilder: widget.plannerPageBuilder,
                insightsPageBuilder: widget.insightsPageBuilder,
                activityPageBuilder: widget.activityPageBuilder,
                privacyServiceBuilder: widget.privacyServiceBuilder,
                notificationsPageBuilder: widget.notificationsPageBuilder,
                onSessionAuthorized: widget.onSessionAuthorized,
                onBeforeSignOut: widget.onBeforeSignOut,
              );
      },
    );
  }
}

// Discard pages and their data when the Firebase user changes.
class _SessionNavigator extends StatefulWidget {
  const _SessionNavigator({
    super.key,
    required this.auth,
    required this.session,
    required this.habitsPageBuilder,
    required this.sleepPageBuilder,
    required this.nutritionPageBuilder,
    required this.profilePageBuilder,
    required this.plannerPageBuilder,
    required this.insightsPageBuilder,
    required this.activityPageBuilder,
    required this.privacyServiceBuilder,
    required this.notificationsPageBuilder,
    required this.onSessionAuthorized,
    required this.onBeforeSignOut,
  });

  final AuthRepository auth;
  final AuthSession session;
  final Widget Function(AuthSession)? habitsPageBuilder;
  final Widget Function(AuthSession)? sleepPageBuilder;
  final Widget Function(AuthSession)? nutritionPageBuilder;
  final Widget Function(AuthSession)? profilePageBuilder;
  final Widget Function(AuthSession)? plannerPageBuilder;
  final Widget Function(AuthSession)? insightsPageBuilder;
  final Widget Function(AuthSession)? activityPageBuilder;
  final PrivacyService Function(AuthSession)? privacyServiceBuilder;
  final Widget Function(AuthSession)? notificationsPageBuilder;
  final Future<void> Function(String ownerUid)? onSessionAuthorized;
  final Future<void> Function(String ownerUid)? onBeforeSignOut;

  @override
  State<_SessionNavigator> createState() => _SessionNavigatorState();
}

class _SessionNavigatorState extends State<_SessionNavigator> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<Object?>(
      onPopWithResult: (result) => _navigator.currentState?.maybePop(result),
      child: Navigator(
        key: _navigator,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (context) => _SessionPage(
            auth: widget.auth,
            session: widget.session,
            habitsPageBuilder: widget.habitsPageBuilder,
            sleepPageBuilder: widget.sleepPageBuilder,
            nutritionPageBuilder: widget.nutritionPageBuilder,
            profilePageBuilder: widget.profilePageBuilder,
            plannerPageBuilder: widget.plannerPageBuilder,
            insightsPageBuilder: widget.insightsPageBuilder,
            activityPageBuilder: widget.activityPageBuilder,
            privacyServiceBuilder: widget.privacyServiceBuilder,
            notificationsPageBuilder: widget.notificationsPageBuilder,
            onSessionAuthorized: widget.onSessionAuthorized,
            onBeforeSignOut: widget.onBeforeSignOut,
          ),
        ),
      ),
    );
  }
}

enum _ShellTabId { overview, discipline, journal, notifications, account }

class _ShellTabSpec {
  final _ShellTabId id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Color accentColor;
  final Color softColor;

  const _ShellTabSpec({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.accentColor,
    required this.softColor,
  });
}

class _SubTabSpec {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color softColor;
  final Widget Function() buildPage;

  const _SubTabSpec({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.softColor,
    required this.buildPage,
  });
}

class _SessionPage extends StatefulWidget {
  const _SessionPage({
    required this.auth,
    required this.session,
    required this.habitsPageBuilder,
    required this.sleepPageBuilder,
    required this.nutritionPageBuilder,
    required this.profilePageBuilder,
    required this.plannerPageBuilder,
    required this.insightsPageBuilder,
    required this.activityPageBuilder,
    required this.privacyServiceBuilder,
    required this.notificationsPageBuilder,
    required this.onSessionAuthorized,
    required this.onBeforeSignOut,
  });

  final AuthRepository auth;
  final AuthSession session;
  final Widget Function(AuthSession)? habitsPageBuilder;
  final Widget Function(AuthSession)? sleepPageBuilder;
  final Widget Function(AuthSession)? nutritionPageBuilder;
  final Widget Function(AuthSession)? profilePageBuilder;
  final Widget Function(AuthSession)? plannerPageBuilder;
  final Widget Function(AuthSession)? insightsPageBuilder;
  final Widget Function(AuthSession)? activityPageBuilder;
  final PrivacyService Function(AuthSession)? privacyServiceBuilder;
  final Widget Function(AuthSession)? notificationsPageBuilder;
  final Future<void> Function(String ownerUid)? onSessionAuthorized;
  final Future<void> Function(String ownerUid)? onBeforeSignOut;

  @override
  State<_SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<_SessionPage> {
  late Future<({bool allowed, String message})> _dataAccess = _checkAccess();
  bool _signingOut = false;
  bool _privacyBusy = false;
  String? _signOutError;
  String? _privacyMessage;

  // Điều hướng thuần tab (không lặp menu nút mở trang) + lazy cache để tối ưu hiệu suất.
  int _selectedTabIndex = 0;
  int _disciplineSubIndex = 0;
  int _journalSubIndex = 0;
  int _accountSubIndex = 0;
  final Map<String, Widget> _cachedPages = {};

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() {
      _signingOut = true;
      _signOutError = null;
    });
    try {
      if (widget.onBeforeSignOut case final cleanup?) {
        try {
          await cleanup(widget.session.uid);
        } catch (_) {
          // Không để lỗi dọn thông báo/token chặn thao tác đăng xuất.
        }
      }
      await widget.auth.signOut();
    } catch (error) {
      if (mounted) setState(() => _signOutError = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _exportData() async {
    final builder = widget.privacyServiceBuilder;
    if (builder == null || _privacyBusy) return;
    setState(() {
      _privacyBusy = true;
      _privacyMessage = null;
    });
    try {
      final exported = await builder(widget.session).exportMyData();
      if (!mounted) return;
      await Clipboard.setData(ClipboardData(text: exported));
      if (mounted) {
        setState(
          () => _privacyMessage = 'Đã sao chép dữ liệu xuất ra clipboard.',
        );
      }
    } on PrivacyException catch (error) {
      if (mounted) setState(() => _privacyMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _privacyMessage = 'Không thể xuất dữ liệu. Hãy thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _privacyBusy = false);
    }
  }

  Future<void> _deleteData() async {
    final builder = widget.privacyServiceBuilder;
    if (builder == null || _privacyBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => AlertDialog(
        icon: const AppIconBadge(
          icon: Icons.delete_forever_outlined,
          color: AppColors.danger,
          background: AppColors.dangerSoft,
          size: 46,
          iconSize: 24,
        ),
        title: const Text('Xóa tài khoản và dữ liệu?'),
        content: const Text(
          'Thao tác này xóa dữ liệu cloud, ảnh, tuyến, token và tài khoản đăng nhập. Không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _privacyBusy = true;
      _privacyMessage = null;
    });
    var cloudDeleted = false;
    try {
      await builder(widget.session).deleteMyData();
      cloudDeleted = true;
      if (widget.onBeforeSignOut case final cleanup?) {
        try {
          await cleanup(widget.session.uid);
        } catch (_) {
          // Không chặn xóa tài khoản nếu tác vụ dọn notification không thành công.
        }
      }
      await widget.auth.deleteAccount(widget.session.uid);
      if (mounted) {
        setState(() => _privacyMessage = 'Đã xóa dữ liệu và tài khoản.');
      }
    } on PrivacyException catch (error) {
      if (mounted) setState(() => _privacyMessage = error.message);
    } catch (error) {
      if (mounted) {
        setState(
          () => _privacyMessage = cloudDeleted
              ? 'Dữ liệu cloud đã được xóa, nhưng tài khoản chưa xóa: ${authErrorMessage(error)}'
              : authErrorMessage(error),
        );
      }
    } finally {
      if (mounted) setState(() => _privacyBusy = false);
    }
  }

  Future<({bool allowed, String message})> _checkAccess() async {
    try {
      final allowed = await widget.auth.hasDataAccess(refresh: true);
      if (allowed && mounted) {
        if (widget.onSessionAuthorized case final activate?) {
          unawaited(
            activate(widget.session.uid).catchError((Object _) {
              // Không làm gián đoạn luồng xác minh quyền nếu đồng bộ nền tạm lỗi.
            }),
          );
        }
      }
      return (
        allowed: allowed,
        message: allowed
            ? 'Tài khoản đã được cấp quyền truy cập dữ liệu.'
            : 'Tài khoản đang chờ quyền truy cập dữ liệu. Liên hệ nhóm trưởng để cấp quyền, rồi kiểm tra lại.',
      );
    } catch (error) {
      return (allowed: false, message: authErrorMessage(error));
    }
  }

  void _refreshAccess() {
    setState(() {
      _cachedPages.clear();
      _dataAccess = _checkAccess();
    });
  }

  /// Xây dựng danh sách tab thuần, mỗi tính năng chỉ xuất hiện duy nhất tại 1 tab hợp lý.
  /// - Khi có `insightsPageBuilder` (app đầy đủ): `Tổng quan` là tab đầu tiên (hiển thị thẳng Dashboard tuần).
  /// - Khi không có `insightsPageBuilder` (ví dụ chế độ chạy độc lập 1 phân hệ): `Cá nhân` ở đầu để kiểm soát phiên.
  List<_ShellTabSpec> _buildTabs() {
    final hasOverview = widget.insightsPageBuilder != null;
    final hasDiscipline =
        widget.habitsPageBuilder != null || widget.plannerPageBuilder != null;
    final hasJournal =
        widget.activityPageBuilder != null ||
        widget.sleepPageBuilder != null ||
        widget.nutritionPageBuilder != null;
    final hasNotifications = widget.notificationsPageBuilder != null;

    const overviewTab = _ShellTabSpec(
      id: _ShellTabId.overview,
      label: 'Tổng quan',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      accentColor: AppColors.featureInsights,
      softColor: AppColors.featureInsightsSoft,
    );
    const disciplineTab = _ShellTabSpec(
      id: _ShellTabId.discipline,
      label: 'Kỷ luật',
      icon: Icons.task_alt_outlined,
      selectedIcon: Icons.task_alt_rounded,
      accentColor: AppColors.featureHabits,
      softColor: AppColors.featureHabitsSoft,
    );
    const journalTab = _ShellTabSpec(
      id: _ShellTabId.journal,
      label: 'Nhật ký',
      icon: Icons.auto_stories_outlined,
      selectedIcon: Icons.auto_stories_rounded,
      accentColor: AppColors.featureActivity,
      softColor: AppColors.featureActivitySoft,
    );
    const notificationsTab = _ShellTabSpec(
      id: _ShellTabId.notifications,
      label: 'Nhắc lịch',
      icon: Icons.notifications_outlined,
      selectedIcon: Icons.notifications_active_rounded,
      accentColor: AppColors.featureNotifications,
      softColor: AppColors.featureNotificationsSoft,
    );
    const accountTab = _ShellTabSpec(
      id: _ShellTabId.account,
      label: 'Cá nhân',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      accentColor: AppColors.featureProfile,
      softColor: AppColors.featureProfileSoft,
    );

    if (hasOverview) {
      return [
        overviewTab,
        if (hasDiscipline) disciplineTab,
        if (hasJournal) journalTab,
        if (hasNotifications) notificationsTab,
        accountTab,
      ];
    }

    return [
      accountTab,
      if (hasDiscipline) disciplineTab,
      if (hasJournal) journalTab,
      if (hasNotifications) notificationsTab,
    ];
  }

  Widget _resolveCachedPage(
    String cacheKey,
    Widget Function(AuthSession) builder,
  ) {
    return _cachedPages.putIfAbsent(
      cacheKey,
      () => RepaintBoundary(child: builder(widget.session)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _buildTabs();
    final safeTabIndex = _selectedTabIndex.clamp(0, tabs.length - 1);
    final activeTab = tabs[safeTabIndex];
    final showNavigation = tabs.length > 1;

    return FutureBuilder<({bool allowed, String message})>(
      future: _dataAccess,
      builder: (context, snapshot) {
        final isDone = snapshot.connectionState == ConnectionState.done;
        final isAllowed = isDone && snapshot.data?.allowed == true;
        final accessMessage = isDone
            ? snapshot.requireData.message
            : 'Đang kiểm tra quyền truy cập dữ liệu…';

        return LayoutBuilder(
          builder: (context, constraints) {
            final useRail = showNavigation && constraints.maxWidth >= 840;
            final availableWidth = useRail
                ? constraints.maxWidth - 84
                : constraints.maxWidth;

            final activeBody = _buildActiveTabBody(
              tabId: activeTab.id,
              isDone: isDone,
              isAllowed: isAllowed,
              accessMessage: accessMessage,
              availableWidth: availableWidth,
            );

            return Scaffold(
              bottomNavigationBar: showNavigation && !useRail
                  ? DecoratedBox(
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.border, width: 1),
                        ),
                      ),
                      child: NavigationBar(
                        key: const Key('main_bottom_navigation'),
                        selectedIndex: safeTabIndex,
                        indicatorColor: activeTab.softColor,
                        onDestinationSelected: (index) =>
                            setState(() => _selectedTabIndex = index),
                        destinations: [
                          for (final tab in tabs)
                            NavigationDestination(
                              icon: Icon(tab.icon),
                              selectedIcon: Icon(
                                tab.selectedIcon,
                                color: tab.accentColor,
                              ),
                              label: tab.label,
                            ),
                        ],
                      ),
                    )
                  : null,
              body: useRail
                  ? Row(
                      children: [
                        Container(
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            border: Border(
                              right: BorderSide(
                                color: AppColors.border,
                                width: 1,
                              ),
                            ),
                          ),
                          child: NavigationRail(
                            key: const Key('main_navigation_rail'),
                            selectedIndex: safeTabIndex,
                            labelType: NavigationRailLabelType.all,
                            indicatorColor: activeTab.softColor,
                            onDestinationSelected: (index) =>
                                setState(() => _selectedTabIndex = index),
                            leading: const Padding(
                              padding: EdgeInsets.only(top: 14, bottom: 10),
                              child: AppIconBadge(
                                icon: Icons.eco_rounded,
                                size: 38,
                                iconSize: 20,
                                radius: 12,
                              ),
                            ),
                            destinations: [
                              for (final tab in tabs)
                                NavigationRailDestination(
                                  icon: Icon(tab.icon),
                                  selectedIcon: Icon(
                                    tab.selectedIcon,
                                    color: tab.accentColor,
                                  ),
                                  label: Text(tab.label),
                                ),
                            ],
                          ),
                        ),
                        Expanded(child: activeBody),
                      ],
                    )
                  : activeBody,
            );
          },
        );
      },
    );
  }

  Widget _buildActiveTabBody({
    required _ShellTabId tabId,
    required bool isDone,
    required bool isAllowed,
    required String accessMessage,
    required double availableWidth,
  }) {
    // Tab Cá nhân luôn cho xem phiên đăng nhập / kiểm tra quyền / đăng xuất ngay cả khi chưa được cấp claim.
    if (tabId == _ShellTabId.account) {
      return _buildAccountTab(
        isDone: isDone,
        isAllowed: isAllowed,
        accessMessage: accessMessage,
        availableWidth: availableWidth,
      );
    }

    // Các tab dữ liệu khác bị khóa an toàn cho đến khi claim `role: authenticated` được xác minh.
    if (!isAllowed) {
      return _buildSessionAccountView(
        isDone: isDone,
        isAllowed: isAllowed,
        accessMessage: accessMessage,
        availableWidth: availableWidth,
        showAppBar: true,
      );
    }

    switch (tabId) {
      case _ShellTabId.overview:
        return _resolveCachedPage('insights', widget.insightsPageBuilder!);

      case _ShellTabId.discipline:
        final subs = <_SubTabSpec>[
          if (widget.habitsPageBuilder case final build?)
            _SubTabSpec(
              id: 'habits',
              label: 'Thói quen',
              icon: Icons.check_circle_outline_rounded,
              color: AppColors.featureHabits,
              softColor: AppColors.featureHabitsSoft,
              buildPage: () => _resolveCachedPage('habits', build),
            ),
          if (widget.plannerPageBuilder case final build?)
            _SubTabSpec(
              id: 'planner',
              label: 'Lịch tuần',
              icon: Icons.calendar_view_week_rounded,
              color: AppColors.featurePlanner,
              softColor: AppColors.featurePlannerSoft,
              buildPage: () => _resolveCachedPage('planner', build),
            ),
        ];
        return _buildSubTabHost(
          subTabs: subs,
          selectedIndex: _disciplineSubIndex,
          onSelect: (i) => setState(() => _disciplineSubIndex = i),
        );

      case _ShellTabId.journal:
        final subs = <_SubTabSpec>[
          if (widget.activityPageBuilder case final build?)
            _SubTabSpec(
              id: 'activity',
              label: 'Vận động',
              icon: Icons.directions_run_rounded,
              color: AppColors.featureActivity,
              softColor: AppColors.featureActivitySoft,
              buildPage: () => _resolveCachedPage('activity', build),
            ),
          if (widget.sleepPageBuilder case final build?)
            _SubTabSpec(
              id: 'sleep',
              label: 'Giấc ngủ',
              icon: Icons.bedtime_outlined,
              color: AppColors.featureSleep,
              softColor: AppColors.featureSleepSoft,
              buildPage: () => _resolveCachedPage('sleep', build),
            ),
          if (widget.nutritionPageBuilder case final build?)
            _SubTabSpec(
              id: 'nutrition',
              label: 'Bữa ăn',
              icon: Icons.restaurant_menu_rounded,
              color: AppColors.featureNutrition,
              softColor: AppColors.featureNutritionSoft,
              buildPage: () => _resolveCachedPage('nutrition', build),
            ),
        ];
        return _buildSubTabHost(
          subTabs: subs,
          selectedIndex: _journalSubIndex,
          onSelect: (i) => setState(() => _journalSubIndex = i),
        );

      case _ShellTabId.notifications:
        return _resolveCachedPage(
          'notifications',
          widget.notificationsPageBuilder!,
        );

      case _ShellTabId.account:
        return const SizedBox.shrink();
    }
  }

  Widget _buildAccountTab({
    required bool isDone,
    required bool isAllowed,
    required String accessMessage,
    required double availableWidth,
  }) {
    final profileBuilder = widget.profilePageBuilder;
    if (profileBuilder == null || !isAllowed) {
      return _buildSessionAccountView(
        isDone: isDone,
        isAllowed: isAllowed,
        accessMessage: accessMessage,
        availableWidth: availableWidth,
        showAppBar: true,
      );
    }

    final subs = <_SubTabSpec>[
      _SubTabSpec(
        id: 'account_session',
        label: 'Tài khoản',
        icon: Icons.shield_outlined,
        color: AppColors.primary,
        softColor: AppColors.primarySoft,
        buildPage: () => _buildSessionAccountView(
          isDone: isDone,
          isAllowed: isAllowed,
          accessMessage: accessMessage,
          availableWidth: availableWidth,
          showAppBar: false,
        ),
      ),
      _SubTabSpec(
        id: 'profile',
        label: 'Hồ sơ & Lịch',
        icon: Icons.person_outline_rounded,
        color: AppColors.featureProfile,
        softColor: AppColors.featureProfileSoft,
        buildPage: () => _resolveCachedPage('profile', profileBuilder),
      ),
    ];

    return _buildSubTabHost(
      subTabs: subs,
      selectedIndex: _accountSubIndex,
      onSelect: (i) => setState(() => _accountSubIndex = i),
    );
  }

  Widget _buildSubTabHost({
    required List<_SubTabSpec> subTabs,
    required int selectedIndex,
    required ValueChanged<int> onSelect,
  }) {
    if (subTabs.isEmpty) return const SizedBox.shrink();
    final safeIdx = selectedIndex.clamp(0, subTabs.length - 1);
    final selected = subTabs[safeIdx];

    if (subTabs.length == 1) {
      return selected.buildPage();
    }

    return Column(
      children: [
        SafeArea(
          bottom: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
            ),
            alignment: Alignment.center,
            child: AppPillTabBar(
              items: [
                for (final sub in subTabs)
                  AppPillTabItem(
                    label: sub.label,
                    icon: sub.icon,
                    accentColor: sub.color,
                    softColor: sub.softColor,
                  ),
              ],
              selectedIndex: safeIdx,
              onSelected: onSelect,
            ),
          ),
        ),
        Expanded(
          // Gỡ phần đệm status bar trên đỉnh để AppBar bên trong khớp liền mạch dưới thanh pill tab.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: SmoothSwitcher(
              duration: AppMotion.fast,
              child: KeyedSubtree(
                key: ValueKey(selected.id),
                child: selected.buildPage(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionAccountView({
    required bool isDone,
    required bool isAllowed,
    required String accessMessage,
    required double availableWidth,
    required bool showAppBar,
  }) {
    final theme = Theme.of(context);
    final email = widget.session.email;
    final initial = (email != null && email.trim().isNotEmpty)
        ? email.trim()[0].toUpperCase()
        : 'H';
    final canManagePrivacy = !_privacyBusy && isDone && isAllowed;
    final hasPrivacy = widget.privacyServiceBuilder != null;
    final isCompact = availableWidth < 540;

    final bodyContent = SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: AppBreakpoints.horizontalPadding(availableWidth),
        vertical: 14,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SmoothEntrance(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppHeroBanner(
                  gradient: AppGradients.brandHero,
                  padding: const EdgeInsets.all(16),
                  radius: AppRadii.xl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Phiên đăng nhập',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (email != null)
                                  Text(
                                    email,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.88,
                                      ),
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  !isDone
                                      ? Icons.hourglass_top_rounded
                                      : (isAllowed
                                            ? Icons.verified_rounded
                                            : Icons.lock_clock_outlined),
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  !isDone
                                      ? 'Đang kiểm tra'
                                      : (isAllowed ? 'Đã cấp quyền' : 'Chờ quyền'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            accessMessage,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.38,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.18,
                            ),
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.38),
                            ),
                          ),
                          onPressed: !isDone || _signingOut
                              ? null
                              : _refreshAccess,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.refresh_rounded, size: 16),
                              SizedBox(width: 6),
                              Text('Kiểm tra lại quyền'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppSurfaceCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasPrivacy) ...[
                        const AppSectionHeader(
                          icon: Icons.shield_outlined,
                          title: 'Quyền riêng tư & Dữ liệu cá nhân',
                          subtitle:
                              'Xuất bản sao dữ liệu hoặc xóa hoàn toàn tài khoản',
                          color: AppColors.featureProfile,
                          background: AppColors.featureProfileSoft,
                        ),
                        const SizedBox(height: 14),
                        if (isCompact) ...[
                          OutlinedButton(
                            onPressed: canManagePrivacy ? _exportData : null,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.download_outlined, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  _privacyBusy
                                      ? 'Đang xử lý…'
                                      : 'Xuất dữ liệu của tôi',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              side: BorderSide(
                                color: AppColors.danger.withValues(alpha: 0.35),
                              ),
                            ),
                            onPressed: canManagePrivacy ? _deleteData : null,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 18),
                                SizedBox(width: 8),
                                Text('Xóa tài khoản và dữ liệu'),
                              ],
                            ),
                          ),
                        ] else
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: canManagePrivacy
                                      ? _exportData
                                      : null,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.download_outlined,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          _privacyBusy
                                              ? 'Đang xử lý…'
                                              : 'Xuất dữ liệu của tôi',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    side: BorderSide(
                                      color: AppColors.danger.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                  onPressed: canManagePrivacy
                                      ? _deleteData
                                      : null,
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'Xóa tài khoản và dữ liệu',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 14),
                      ],
                      if (_privacyMessage case final message?) ...[
                        AppNoticeBanner(
                          message: message,
                          tone: message.startsWith('Đã ')
                              ? AppBannerTone.success
                              : AppBannerTone.warning,
                          liveRegion: true,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (_signOutError case final error?) ...[
                        AppNoticeBanner(
                          message: error,
                          tone: AppBannerTone.danger,
                          liveRegion: true,
                        ),
                        const SizedBox(height: 10),
                      ],
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.surfaceSoft,
                          foregroundColor: theme.colorScheme.onSurface,
                        ),
                        onPressed: _signingOut || _privacyBusy
                            ? null
                            : _signOut,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.logout_rounded, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              _signingOut ? 'Đang đăng xuất…' : 'Đăng xuất',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!showAppBar) {
      return SafeArea(top: false, child: bodyContent);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: Icons.eco_rounded,
              size: 32,
              iconSize: 18,
              radius: 10,
            ),
            SizedBox(width: 10),
            Text('HealthyLife'),
          ],
        ),
      ),
      body: SafeArea(top: false, child: bodyContent),
    );
  }
}
