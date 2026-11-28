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
                    size: 52,
                    iconSize: 26,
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

class _FeatureEntry {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color background;
  final Widget Function(AuthSession)? builder;

  const _FeatureEntry({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.background,
    required this.builder,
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

  List<_FeatureEntry> get _features => [
    _FeatureEntry(
      label: 'Mở hồ sơ và lịch',
      subtitle: 'Hồ sơ cá nhân, mục tiêu, dị ứng & giờ bận',
      icon: Icons.person_outline_rounded,
      color: AppColors.featureProfile,
      background: AppColors.featureProfileSoft,
      builder: widget.profilePageBuilder,
    ),
    _FeatureEntry(
      label: 'Mở lịch tuần',
      subtitle: 'Lập kế hoạch nháp, duyệt lịch & theo dõi ngày',
      icon: Icons.calendar_view_week_rounded,
      color: AppColors.featurePlanner,
      background: AppColors.featurePlannerSoft,
      builder: widget.plannerPageBuilder,
    ),
    _FeatureEntry(
      label: 'Mở thói quen',
      subtitle: 'Check-in hằng ngày và duy trì chuỗi kỷ luật',
      icon: Icons.check_circle_outline_rounded,
      color: AppColors.featureHabits,
      background: AppColors.featureHabitsSoft,
      builder: widget.habitsPageBuilder,
    ),
    _FeatureEntry(
      label: 'Mở nhật ký ngủ',
      subtitle: 'Theo dõi giấc ngủ tự ghi & lịch sinh hoạt 24h',
      icon: Icons.bedtime_outlined,
      color: AppColors.featureSleep,
      background: AppColors.featureSleepSoft,
      builder: widget.sleepPageBuilder,
    ),
    _FeatureEntry(
      label: 'Nhật ký vận động',
      subtitle: 'Ghi buổi tập GPS trong phiên hoặc nhập thủ công',
      icon: Icons.directions_run_rounded,
      color: AppColors.featureActivity,
      background: AppColors.featureActivitySoft,
      builder: widget.activityPageBuilder,
    ),
    _FeatureEntry(
      label: 'Mở nhật ký bữa ăn',
      subtitle: 'Gợi ý món phù hợp & lưu ảnh riêng tư',
      icon: Icons.restaurant_menu_rounded,
      color: AppColors.featureNutrition,
      background: AppColors.featureNutritionSoft,
      builder: widget.nutritionPageBuilder,
    ),
    _FeatureEntry(
      label: 'Mở tổng kết tuần',
      subtitle: 'Dashboard tổng hợp tiến độ các mảng trong tuần',
      icon: Icons.insights_rounded,
      color: AppColors.featureInsights,
      background: AppColors.featureInsightsSoft,
      builder: widget.insightsPageBuilder,
    ),
    _FeatureEntry(
      label: 'Mở nhắc lịch & giờ yên lặng',
      subtitle: 'Nhắc thông báo cục bộ, múi giờ & giờ nghỉ',
      icon: Icons.notifications_active_outlined,
      color: AppColors.featureNotifications,
      background: AppColors.featureNotificationsSoft,
      builder: widget.notificationsPageBuilder,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = widget.session.email;
    final initial = (email != null && email.trim().isNotEmpty)
        ? email.trim()[0].toUpperCase()
        : 'H';
    final availableFeatures = _features
        .where((entry) => entry.builder != null)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: Icons.eco_rounded,
              size: 30,
              iconSize: 17,
              radius: 9,
            ),
            SizedBox(width: 10),
            Text('HealthyLife'),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 920 ? 3 : (width >= 580 ? 2 : 1);

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: AppBreakpoints.horizontalPadding(width),
                vertical: 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: SmoothEntrance(
                    child: FutureBuilder<({bool allowed, String message})>(
                      future: _dataAccess,
                      builder: (context, snapshot) {
                        final isDone =
                            snapshot.connectionState == ConnectionState.done;
                        final isAllowed = isDone && snapshot.data?.allowed == true;
                        final accessMessage = isDone
                            ? snapshot.requireData.message
                            : 'Đang kiểm tra quyền truy cập dữ liệu…';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Thẻ thông tin phiên đăng nhập & trạng thái quyền
                            _buildSessionHeaderCard(
                              theme: theme,
                              initial: initial,
                              email: email,
                              isDone: isDone,
                              isAllowed: isAllowed,
                              accessMessage: accessMessage,
                            ),
                            if (availableFeatures.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              AppSectionHeader(
                                icon: Icons.grid_view_rounded,
                                title: 'Không gian sức khỏe & kỷ luật',
                                trailing: AppStatusPill(
                                  label: '${availableFeatures.length} mục',
                                  color: AppColors.textSecondary,
                                  background: AppColors.surfaceSoft,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _buildFeatureGrid(
                                features: availableFeatures,
                                columns: columns,
                                canOpen: isAllowed && !_signingOut,
                              ),
                            ],
                            const SizedBox(height: 14),
                            // 2. Khu vực quyền riêng tư & tài khoản
                            _buildAccountCard(
                              theme: theme,
                              isDone: isDone,
                              isAllowed: isAllowed,
                              isCompact: width < 580,
                            ),
                            const SizedBox(height: 12),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSessionHeaderCard({
    required ThemeData theme,
    required String initial,
    required String? email,
    required bool isDone,
    required bool isAllowed,
    required String accessMessage,
  }) {
    final bannerTone = !isDone
        ? AppBannerTone.neutral
        : (isAllowed ? AppBannerTone.success : AppBannerTone.warning);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: AppRadii.xl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryMuted],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phiên đăng nhập',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (email != null)
                      Text(
                        email,
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                onPressed: !isDone || _signingOut
                    ? null
                    : () => setState(() {
                        _dataAccess = _checkAccess();
                      }),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, size: 15),
                    SizedBox(width: 5),
                    Text('Kiểm tra lại quyền', style: TextStyle(fontSize: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppNoticeBanner(
            message: accessMessage,
            tone: bannerTone,
            liveRegion: true,
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid({
    required List<_FeatureEntry> features,
    required int columns,
    required bool canOpen,
  }) {
    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < features.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildFeatureTile(features[i], canOpen: canOpen, compactGrid: false),
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < features.length; i += columns) {
      final slice = features.skip(i).take(columns).toList();
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + columns < features.length ? 12 : 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < columns; j++) ...[
                  if (j > 0) const SizedBox(width: 12),
                  Expanded(
                    child: j < slice.length
                        ? _buildFeatureTile(
                            slice[j],
                            canOpen: canOpen,
                            compactGrid: true,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _buildFeatureTile(
    _FeatureEntry entry, {
    required bool canOpen,
    required bool compactGrid,
  }) {
    final theme = Theme.of(context);
    final buildPage = entry.builder!;

    return FilledButton(
      onPressed: canOpen
          ? () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => buildPage(widget.session)),
            )
          : null,
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll(0),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: 14,
            vertical: compactGrid ? 16 : 13,
          ),
        ),
        alignment: AlignmentDirectional.centerStart,
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.surfaceSoft;
          }
          if (states.contains(WidgetState.hovered)) {
            return const Color(0xFFFAFDFB);
          }
          return AppColors.surface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.textMuted;
          }
          return AppColors.textPrimary;
        }),
        overlayColor: WidgetStatePropertyAll(
          entry.color.withValues(alpha: 0.08),
        ),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return const BorderSide(color: AppColors.borderSubtle);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return BorderSide(color: entry.color.withValues(alpha: 0.45));
          }
          return const BorderSide(color: AppColors.border);
        }),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      ),
      child: compactGrid
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    AppIconBadge(
                      icon: entry.icon,
                      color: canOpen ? entry.color : AppColors.textMuted,
                      background: canOpen
                          ? entry.background
                          : AppColors.surfaceMuted,
                      size: 40,
                      iconSize: 20,
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: canOpen
                          ? AppColors.textMuted
                          : AppColors.border,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  entry.label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: canOpen
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  entry.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: canOpen
                        ? AppColors.textSecondary
                        : AppColors.textMuted,
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            )
          : Row(
              children: [
                AppIconBadge(
                  icon: entry.icon,
                  color: canOpen ? entry.color : AppColors.textMuted,
                  background: canOpen
                      ? entry.background
                      : AppColors.surfaceMuted,
                  size: 42,
                  iconSize: 21,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: canOpen
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: canOpen
                              ? AppColors.textSecondary
                              : AppColors.textMuted,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: canOpen ? AppColors.textMuted : AppColors.border,
                ),
              ],
            ),
    );
  }

  Widget _buildAccountCard({
    required ThemeData theme,
    required bool isDone,
    required bool isAllowed,
    required bool isCompact,
  }) {
    final canManagePrivacy = !_privacyBusy && isDone && isAllowed;
    final hasPrivacy = widget.privacyServiceBuilder != null;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasPrivacy) ...[
            const AppSectionHeader(
              icon: Icons.shield_outlined,
              title: 'Tài khoản & Quyền riêng tư',
              color: AppColors.textSecondary,
              background: AppColors.surfaceSoft,
            ),
            const SizedBox(height: 12),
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
                      _privacyBusy ? 'Đang xử lý…' : 'Xuất dữ liệu của tôi',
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
                      onPressed: canManagePrivacy ? _exportData : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.download_outlined, size: 18),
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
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
            const SizedBox(height: 10),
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
              foregroundColor: AppColors.textPrimary,
            ),
            onPressed: _signingOut || _privacyBusy ? null : _signOut,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.logout_rounded, size: 18),
                const SizedBox(width: 8),
                Text(_signingOut ? 'Đang đăng xuất…' : 'Đăng xuất'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
