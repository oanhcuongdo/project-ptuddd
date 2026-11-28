import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../profile/domain/profile_time.dart';
import '../../domain/entities/approved_plan_reminder_item.dart';
import '../../domain/entities/scheduled_reminder.dart';
import '../../domain/logic/notification_privacy_formatter.dart';
import '../../domain/repositories/local_notification_gateway.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/services/notification_account_coordinator.dart';
import '../controllers/notification_controller.dart';
import '../widgets/quiet_hours_dialog.dart';

/// Màn hình quản lý **Nhắc lịch cục bộ, Giờ yên lặng & Quyền riêng tư màn hình khóa** (Issue #6).
///
/// - Tự thích ứng bố cục: 1 cột trên Android (`< 760px`) và 2 cột trên Web/màn rộng (`>= 760px`).
/// - Chỉ tạo nhắc cho các mục thuộc lịch **đã duyệt (`approved`)**; hiển thị rõ mục nháp bị loại.
/// - Tôn trọng giờ yên lặng (ban đêm lẫn ca đêm), hỗ trợ tạm hoãn (snooze), đổi múi giờ,
///   khôi phục lịch khi mở lại ứng dụng và cảnh báo rõ khi quyền thông báo bị tắt.
class NotificationsPage extends StatefulWidget {
  final NotificationRepository repository;
  final LocalNotificationGateway gateway;
  final String currentUserId;
  final NotificationAccountCoordinator? accountCoordinator;
  final DateTime Function()? nowProvider;

  const NotificationsPage({
    super.key,
    required this.repository,
    required this.gateway,
    required this.currentUserId,
    this.accountCoordinator,
    this.nowProvider,
  });

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage>
    with WidgetsBindingObserver {
  static const double _wideBreakpoint = 760;

  static const List<String> _supportedTimezones = [
    'Asia/Ho_Chi_Minh',
    'Asia/Bangkok',
    'Asia/Singapore',
    'Asia/Tokyo',
    'Asia/Seoul',
    'Europe/London',
    'America/New_York',
    'America/Los_Angeles',
    'UTC',
  ];

  late final NotificationController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = NotificationController(
      repository: widget.repository,
      gateway: widget.gateway,
      currentUserId: widget.currentUserId,
      accountCoordinator: widget.accountCoordinator,
      nowProvider: widget.nowProvider,
    );
    _controller.loadAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshOnAppResumed();
    }
  }

  Future<void> _openQuietHoursDialog() async {
    final prefs = _controller.preferences;
    final result = await showDialog<QuietHoursDialogResult>(
      context: context,
      builder: (_) => QuietHoursDialog(
        initialStartMinute: prefs.quietHoursStartMinute,
        initialEndMinute: prefs.quietHoursEndMinute,
      ),
    );
    if (!mounted || result == null) return;

    if (result is SaveQuietHoursResult) {
      await _controller.updatePreferences(
        prefs.copyWith(
          quietHoursStartMinute: result.startMinute,
          quietHoursEndMinute: result.endMinute,
        ),
      );
    } else if (result is DisableQuietHoursResult) {
      await _controller.updatePreferences(
        prefs.copyWith(clearQuietHours: true),
      );
    }
  }

  String _formatZonedClock(DateTime utcInstant, String timezoneName) {
    final location =
        profileLocation(timezoneName) ??
        profileLocation(defaultProfileZone) ??
        tz.UTC;
    final zoned = tz.TZDateTime.from(utcInstant.toUtc(), location);
    final hh = zoned.hour.toString().padLeft(2, '0');
    final mm = zoned.minute.toString().padLeft(2, '0');
    final dd = zoned.day.toString().padLeft(2, '0');
    final mo = zoned.month.toString().padLeft(2, '0');
    return '$hh:$mm • $dd/$mo';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhắc lịch & Giờ yên lặng'),
        actions: [
          Semantics(
            button: true,
            label: 'Đồng bộ lại toàn bộ nhắc lịch cục bộ',
            child: IconButton(
              key: const Key('notifications_resync_button'),
              tooltip: 'Đồng bộ lại lịch nhắc',
              onPressed: () => _controller.syncNow(forceReschedule: true),
              icon: const Icon(Icons.sync_rounded),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            if (_controller.isLoading && !_controller.hasLoadedOnce) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIconBadge(
                        icon: Icons.notifications_active_outlined,
                        color: AppColors.featureNotifications,
                        background: AppColors.featureNotificationsSoft,
                        size: 52,
                        iconSize: 26,
                        radius: 16,
                      ),
                      SizedBox(height: 16),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Đang tải cấu hình nhắc lịch và kiểm tra quyền...',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            if (_controller.loadError != null && !_controller.hasLoadedOnce) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: AppSurfaceCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIconBadge(
                            icon: Icons.error_outline_rounded,
                            color: AppColors.danger,
                            background: AppColors.dangerSoft,
                            size: 50,
                            iconSize: 25,
                            radius: 16,
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Không thể tải cấu hình nhắc lịch',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _controller.loadError!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _controller.loadAll,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= _wideBreakpoint;
                final hPad = AppBreakpoints.horizontalPadding(
                  constraints.maxWidth,
                );
                if (isWide) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 20),
                        child: SmoothEntrance(
                          child: Row(
                            key: const Key('notifications_wide_layout'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: SingleChildScrollView(
                                  child: _buildSettingsColumn(context),
                                ),
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                flex: 6,
                                child: SingleChildScrollView(
                                  child: _buildScheduleColumn(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }
                return SingleChildScrollView(
                  key: const Key('notifications_compact_layout'),
                  padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 24),
                  child: SmoothEntrance(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSettingsColumn(context),
                        const SizedBox(height: 16),
                        _buildScheduleColumn(context),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSettingsColumn(BuildContext context) {
    final prefs = _controller.preferences;
    final tzOptions = {
      ..._supportedTimezones,
      prefs.timezone,
      if (_controller.deviceTimezone != null) _controller.deviceTimezone!,
    }.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPermissionBanner(context),
        if (_controller.hasTimezoneMismatch) ...[
          const SizedBox(height: 12),
          _buildTimezoneMismatchBanner(context),
        ],
        if (_controller.actionError != null) ...[
          const SizedBox(height: 12),
          _FeedbackBanner(
            isError: true,
            message: _controller.actionError!,
            onDismiss: _controller.clearActionError,
          ),
        ],
        if (_controller.statusMessage != null) ...[
          const SizedBox(height: 12),
          _FeedbackBanner(
            isError: false,
            message: _controller.statusMessage!,
            onDismiss: _controller.clearStatusMessage,
          ),
        ],
        const SizedBox(height: 12),
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          borderColor: AppColors.featureNotifications.withValues(alpha: 0.24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSectionHeader(
                icon: Icons.tune_rounded,
                title: 'Cài đặt nhắc lịch cục bộ',
                color: AppColors.featureNotifications,
                background: AppColors.featureNotificationsSoft,
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                key: const Key('reminders_enabled_switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Bật nhắc lịch từ lịch đã duyệt'),
                subtitle: const Text(
                  'Ưu tiên thông báo cục bộ theo múi giờ; tự hủy khi sửa/xóa lịch hoặc đăng xuất.',
                ),
                value: prefs.remindersEnabled,
                onChanged: _controller.isMutating
                    ? null
                    : (value) => _controller.updatePreferences(
                        prefs.copyWith(remindersEnabled: value),
                      ),
              ),
              const Divider(height: 18),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIconBadge(
                  icon: Icons.bedtime_outlined,
                  color: AppColors.featureSleep,
                  background: AppColors.featureSleepSoft,
                  size: 38,
                  iconSize: 19,
                ),
                title: const Text('Giờ yên lặng'),
                subtitle: Text(
                  prefs.hasQuietHours
                      ? '${prefs.quietHoursLabel} (${prefs.quietHoursCrossesMidnight ? "qua nửa đêm" : "trong ngày"})'
                      : 'Đang tắt — mọi nhắc lịch phát đúng giờ đã duyệt',
                ),
                trailing: OutlinedButton(
                  key: const Key('edit_quiet_hours_button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: _controller.isMutating
                      ? null
                      : _openQuietHoursDialog,
                  child: const Text('Chỉnh giờ'),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                key: const Key('timezone_dropdown'),
                isExpanded: true,
                initialValue: prefs.timezone,
                decoration: const InputDecoration(
                  labelText: 'Múi giờ nhắc lịch (IANA)',
                  helperText:
                      'Đổi múi giờ sẽ tự động hủy nhắc cũ và đặt lại toàn bộ theo múi giờ mới.',
                  helperMaxLines: 2,
                  prefixIcon: Icon(Icons.public_rounded, size: 19),
                ),
                items: tzOptions
                    .map(
                      (zone) => DropdownMenuItem(
                        value: zone,
                        child: Text(zone, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: _controller.isMutating
                    ? null
                    : (value) {
                        if (value != null && value != prefs.timezone) {
                          _controller.updatePreferences(
                            prefs.copyWith(timezone: value),
                          );
                        }
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                key: const Key('snooze_default_dropdown'),
                isExpanded: true,
                initialValue: prefs.defaultSnoozeMinutes,
                decoration: const InputDecoration(
                  labelText: 'Thời gian tạm hoãn mặc định',
                  prefixIcon: Icon(Icons.snooze_rounded, size: 19),
                ),
                items: const [5, 10, 15, 30]
                    .map(
                      (m) => DropdownMenuItem(value: m, child: Text('$m phút')),
                    )
                    .toList(),
                onChanged: _controller.isMutating
                    ? null
                    : (value) {
                        if (value != null) {
                          _controller.updatePreferences(
                            prefs.copyWith(defaultSnoozeMinutes: value),
                          );
                        }
                      },
              ),
              const Divider(height: 22),
              const ListTile(
                key: Key('lock_screen_privacy_policy_tile'),
                contentPadding: EdgeInsets.zero,
                leading: AppIconBadge(
                  icon: Icons.lock_outline_rounded,
                  color: AppColors.primary,
                  background: AppColors.primarySoft,
                  size: 38,
                  iconSize: 19,
                ),
                title: Text('Quyền riêng tư màn hình khóa (luôn bật)'),
                subtitle: Text(
                  'Thông báo hệ thống luôn ở chế độ riêng tư (VISIBILITY_PRIVATE) với nội dung trung tính, '
                  'không cho phép chuyển sang công khai để màn hình khóa tuyệt đối không lộ thông tin sức khỏe.',
                ),
              ),
              const SizedBox(height: 10),
              Container(
                key: const Key('lock_screen_preview_box'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.screen_lock_portrait_outlined,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Xem trước trên màn hình khóa',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            NotificationPrivacyFormatter.neutralLockScreenTitle,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 2),
                          Text(
                            NotificationPrivacyFormatter.neutralLockScreenBody,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('send_privacy_test_button'),
                onPressed: _controller.permissionStatus.canScheduleLocal
                    ? _controller.sendPrivacyTestNotification
                    : null,
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('Gửi thử thông báo riêng tư'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildDeviceLimitsCard(context),
      ],
    );
  }

  Widget _buildPermissionBanner(BuildContext context) {
    final status = _controller.permissionStatus;
    if (status == NotificationPermissionStatus.granted) {
      return Semantics(
        liveRegion: true,
        child: Container(
          key: const Key('permission_granted_banner'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.successSoft,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.25)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.verified_outlined,
                color: AppColors.success,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Quyền thông báo cục bộ đang bật. Hệ thống đã chống trùng với FCM và tự hủy khi đăng xuất.',
                  style: TextStyle(color: AppColors.success, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isUnsupported =
        status == NotificationPermissionStatus.unsupportedPlatform;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('permission_warning_banner'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.notifications_off_outlined,
                  color: AppColors.danger,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isUnsupported
                        ? 'Nền tảng hiện tại (Web/Desktop) không hỗ trợ hẹn giờ thông báo nền. Bạn vẫn có thể cấu hình giờ yên lặng và xem danh sách lịch trong ứng dụng.'
                        : 'Quyền thông báo đang bị tắt. Hãy cấp quyền hoặc bật trong Cài đặt Android để nhận nhắc lịch; danh sách việc trong app vẫn hiển thị bình thường.',
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (!isUnsupported) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  key: const Key('request_permission_button'),
                  onPressed: _controller.requestNotificationPermission,
                  icon: const Icon(Icons.notifications_active_rounded, size: 17),
                  label: const Text('Cấp quyền thông báo'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimezoneMismatchBanner(BuildContext context) {
    final detected = _controller.deviceTimezone!;
    return Container(
      key: const Key('timezone_mismatch_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.public_rounded, color: AppColors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Phát hiện múi giờ thiết bị ($detected) khác cấu hình (${_controller.preferences.timezone}).',
              style: const TextStyle(color: AppColors.warning, fontSize: 13),
            ),
          ),
          TextButton(
            key: const Key('apply_device_timezone_button'),
            onPressed: () => _controller.applyDeviceTimezone(detected),
            child: const Text('Cập nhật'),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleColumn(BuildContext context) {
    final scheduled = _controller.scheduledReminders;
    final excluded = _controller.excludedItems;
    final tzName = _controller.preferences.timezone;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          borderColor: AppColors.featureNotifications.withValues(alpha: 0.24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSectionHeader(
                icon: Icons.alarm_on_rounded,
                title: 'Nhắc lịch từ lịch đã duyệt (${scheduled.length})',
                color: AppColors.featureNotifications,
                background: AppColors.featureNotificationsSoft,
                trailing: AppStatusPill(
                  label: _controller.preferences.remindersEnabled
                      ? 'Đang bật'
                      : 'Đang tắt',
                  color: _controller.preferences.remindersEnabled
                      ? AppColors.success
                      : AppColors.textSecondary,
                  background: _controller.preferences.remindersEnabled
                      ? AppColors.successSoft
                      : AppColors.surfaceSoft,
                ),
              ),
              const SizedBox(height: 12),
              if (scheduled.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Text(
                    _controller.preferences.remindersEnabled
                        ? 'Chưa có mục nào sắp tới trong lịch đã duyệt để đặt nhắc. Lịch nháp (draft) sẽ không tạo nhắc.'
                        : 'Nhắc lịch cục bộ đang tắt. Toàn bộ thông báo chờ đã được hủy.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...scheduled.map(
                  (reminder) => _ScheduledReminderTile(
                    reminder: reminder,
                    formattedOriginalTime: _formatZonedClock(
                      reminder.originalScheduledAtUtc,
                      tzName,
                    ),
                    formattedEffectiveTime: _formatZonedClock(
                      reminder.effectiveScheduledAtUtc,
                      tzName,
                    ),
                    snoozeMinutes: _controller.preferences.defaultSnoozeMinutes,
                    onSnooze: () => _controller.snoozeReminder(reminder.itemId),
                    onSkip: () => _controller.skipPlanItem(reminder.itemId),
                    onDelete: () => _controller.deletePlanItem(reminder.itemId),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppSurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSectionHeader(
                icon: Icons.filter_list_off_rounded,
                title: 'Mục không đặt nhắc — nháp / đã xong (${excluded.length})',
                color: AppColors.textSecondary,
                background: AppColors.surfaceSoft,
              ),
              const SizedBox(height: 8),
              Text(
                'Chỉ các mục thuộc lịch đã duyệt (approved) mới được tạo nhắc. '
                'Mục nháp, đã hoàn thành hoặc đã bỏ qua luôn bị loại trừ.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              if (excluded.isEmpty)
                Text(
                  'Không có mục bị loại trừ.',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                ...excluded.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.planStatus == PlanApprovalStatus.draft ||
                                  item.itemStatus == PlanItemStatus.draft
                              ? Icons.edit_note_outlined
                              : Icons.check_circle_outline_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${item.itemType.displayLabel} • '
                                'Lịch: ${item.planStatus.name} • Mục: ${item.itemStatus.name}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const AppStatusPill(
                          label: 'Không nhắc',
                          color: AppColors.textSecondary,
                          background: AppColors.surface,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeviceLimitsCard(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionHeader(
            icon: Icons.security_rounded,
            title: 'Giới hạn thực tế thiết bị & bảo mật',
            color: AppColors.info,
            background: AppColors.infoSoft,
          ),
          const SizedBox(height: 10),
          Text(
            '• Android Doze / tiết kiệm pin OEM (Xiaomi, Oppo, Huawei, Samsung) có thể làm trễ '
            'nhắc inexact vài phút; không cam kết chính xác tuyệt đối từng giây khi máy ngủ sâu.\n'
            '• Sau khi khởi động lại máy, receiver BOOT_COMPLETED hỗ trợ khôi phục nhắc, và mở lại '
            'ứng dụng sẽ tự đối chiếu khôi phục nếu hãng chặn chạy nền.\n'
            '• Đăng xuất hoặc đổi tài khoản Firebase sẽ tự hủy toàn bộ nhắc cục bộ và vô hiệu hóa '
            'device_tokens của tài khoản cũ.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ScheduledReminderTile extends StatelessWidget {
  final ScheduledReminder reminder;
  final String formattedOriginalTime;
  final String formattedEffectiveTime;
  final int snoozeMinutes;
  final VoidCallback onSnooze;
  final VoidCallback onSkip;
  final VoidCallback onDelete;

  const _ScheduledReminderTile({
    required this.reminder,
    required this.formattedOriginalTime,
    required this.formattedEffectiveTime,
    required this.snoozeMinutes,
    required this.onSnooze,
    required this.onSkip,
    required this.onDelete,
  });

  static (IconData icon, Color color, Color bg) _typeStyle(
    ReminderItemType type,
  ) {
    return switch (type) {
      ReminderItemType.exercise => (
        Icons.directions_run_rounded,
        AppColors.featureActivity,
        AppColors.featureActivitySoft,
      ),
      ReminderItemType.meal => (
        Icons.restaurant_menu_rounded,
        AppColors.featureNutrition,
        AppColors.featureNutritionSoft,
      ),
      ReminderItemType.sleep => (
        Icons.bedtime_outlined,
        AppColors.featureSleep,
        AppColors.featureSleepSoft,
      ),
      ReminderItemType.habit => (
        Icons.check_circle_outline_rounded,
        AppColors.featureHabits,
        AppColors.featureHabitsSoft,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg) = _typeStyle(reminder.itemType);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconBadge(
                icon: icon,
                color: color,
                background: bg,
                size: 36,
                iconSize: 18,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  reminder.inAppBody,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              AppStatusPill(
                label: formattedEffectiveTime,
                icon: Icons.schedule_rounded,
                color: AppColors.primaryDark,
                background: AppColors.primarySoft,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              AppStatusPill(
                label: reminder.itemType.displayLabel,
                color: color,
                background: bg,
              ),
              if (reminder.deferredByQuietHours)
                AppStatusPill(
                  key: Key('quiet_deferred_badge_${reminder.itemId}'),
                  icon: Icons.bedtime_outlined,
                  label:
                      'Đã dời qua giờ yên lặng (gốc: $formattedOriginalTime)',
                  color: AppColors.featureSleep,
                  background: AppColors.featureSleepSoft,
                ),
              if (reminder.isSnoozed)
                AppStatusPill(
                  key: Key('snoozed_badge_${reminder.itemId}'),
                  icon: Icons.snooze_rounded,
                  label: 'Đang tạm hoãn',
                  color: AppColors.warning,
                  background: AppColors.warningSoft,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                key: Key('snooze_button_${reminder.itemId}'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                onPressed: onSnooze,
                icon: const Icon(Icons.snooze_rounded, size: 16),
                label: Text('Hoãn +$snoozeMinutes phút'),
              ),
              TextButton(
                key: Key('skip_button_${reminder.itemId}'),
                onPressed: onSkip,
                child: const Text('Bỏ qua'),
              ),
              TextButton(
                key: Key('delete_button_${reminder.itemId}'),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: onDelete,
                child: const Text('Xóa mục'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final bool isError;
  final String message;
  final VoidCallback onDismiss;

  const _FeedbackBanner({
    required this.isError,
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return AppNoticeBanner(
      message: message,
      tone: isError ? AppBannerTone.danger : AppBannerTone.success,
      liveRegion: true,
      onDismiss: onDismiss,
      dismissTooltip: 'Đóng thông báo',
    );
  }
}
