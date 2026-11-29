import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../domain/entities/sleep_log.dart';
import '../../domain/repositories/sleep_repository.dart';
import '../controllers/sleep_controller.dart';
import '../widgets/responsive_routine_timeline.dart';
import '../widgets/sleep_log_card.dart';
import '../widgets/sleep_summary_card.dart';
import '../widgets/sleep_window_dialog.dart';
import 'sleep_log_form_page.dart';

enum _CompactSleepSection { logs, timeline }

/// Màn hình chính của module Nhật ký ngủ & Lịch sinh hoạt responsive (Issue #5).
///
/// - Tự thích ứng bố cục: 1 cột có thanh chuyển đổi trên Android (< 760px)
///   và 2 cột song song (Nhật ký & Tổng quan | Lịch sinh hoạt 24h) trên Web/màn hình rộng (>= 760px).
/// - Hỗ trợ đầy đủ trạng thái tải (loading), trống (empty), lỗi (error + thử lại).
/// - Hỗ trợ nhãn truy cập (Semantics) và phím tắt bàn phím:
///   `Alt + N` (thêm nhật ký), `Alt + W` (khoảng ngủ mong muốn),
///   `Alt + R` (tải lại), `Alt + ←/→` (chuyển ngày lịch sinh hoạt).
class SleepPage extends StatefulWidget {
  final SleepRepository repository;
  final String currentUserId;
  final DateTime Function()? nowProvider;

  const SleepPage({
    super.key,
    required this.repository,
    required this.currentUserId,
    this.nowProvider,
  });

  @override
  State<SleepPage> createState() => _SleepPageState();
}

class _SleepPageState extends State<SleepPage> {
  static const double _wideBreakpoint = 760;

  late final SleepController _controller;
  _CompactSleepSection _compactSection = _CompactSleepSection.logs;

  @override
  void initState() {
    super.initState();
    _controller = SleepController(
      repository: widget.repository,
      currentUserId: widget.currentUserId,
      nowProvider: widget.nowProvider,
    );
    _controller.loadAll();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openSleepForm({SleepLog? existing}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SleepLogFormPage(
          initialLog: existing,
          defaultWindow: _controller.sleepWindow,
          referenceNow: _controller.now,
          onSave: ({
            String? existingId,
            required DateTime sleptAt,
            required DateTime wokeAt,
            required AlertnessLevel alertness,
            String? note,
          }) async {
            final ok = await _controller.saveSleepLog(
              existingId: existingId,
              sleptAt: sleptAt,
              wokeAt: wokeAt,
              alertness: alertness,
              note: note,
            );
            return ok
                ? null
                : (_controller.actionError ?? 'Không thể lưu nhật ký.');
          },
        ),
      ),
    );
  }

  Future<void> _openSleepWindowDialog() async {
    final result = await showDialog<SleepWindowDialogResult>(
      context: context,
      builder: (_) => SleepWindowDialog(initialWindow: _controller.sleepWindow),
    );
    if (!mounted || result == null) return;

    if (result is SaveSleepWindowResult) {
      await _controller.saveSleepWindow(result.window);
    } else if (result is ClearSleepWindowResult) {
      await _controller.clearSleepWindow();
    }
  }

  Future<void> _confirmDeleteLog(SleepLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const AppIconBadge(
          icon: Icons.delete_outline_rounded,
          color: AppColors.danger,
          background: AppColors.dangerSoft,
          size: 46,
          iconSize: 24,
        ),
        title: const Text('Xóa nhật ký giấc ngủ?'),
        content: Text(
          'Bạn có chắc muốn xóa bản ghi ngủ (${log.formattedDuration}) này không?',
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
    if (confirmed == true) {
      await _controller.deleteSleepLog(log.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyN, alt: true): () =>
            _openSleepForm(),
        const SingleActivator(LogicalKeyboardKey.keyW, alt: true): () =>
            _openSleepWindowDialog(),
        const SingleActivator(LogicalKeyboardKey.keyR, alt: true): () =>
            _controller.loadAll(),
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () =>
            _controller.shiftSelectedDate(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () =>
            _controller.shiftSelectedDate(1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Giấc ngủ & Lịch sinh hoạt'),
            actions: [
              Semantics(
                button: true,
                label: 'Thiết lập khoảng ngủ mong muốn',
                child: IconButton(
                  tooltip: 'Khoảng ngủ mong muốn (Alt + W)',
                  onPressed: _openSleepWindowDialog,
                  icon: const Icon(Icons.bedtime_outlined),
                ),
              ),
              Semantics(
                button: true,
                label: 'Tải lại dữ liệu giấc ngủ',
                child: IconButton(
                  tooltip: 'Tải lại (Alt + R)',
                  onPressed: _controller.loadAll,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
            ],
          ),
          floatingActionButton: Semantics(
            button: true,
            label: 'Thêm nhật ký giấc ngủ mới',
            child: FloatingActionButton.extended(
              key: const Key('sleep_add_fab'),
              backgroundColor: AppColors.featureSleep,
              foregroundColor: Colors.white,
              onPressed: () => _openSleepForm(),
              tooltip: 'Ghi nhật ký ngủ (Alt + N)',
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ghi giấc ngủ'),
            ),
          ),
          body: SafeArea(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                if (_controller.isLoading && !_controller.hasLoadedOnce) {
                  return _LoadingView();
                }
                if (_controller.loadError != null &&
                    !_controller.hasLoadedOnce) {
                  return _LoadErrorView(
                    message: _controller.loadError!,
                    onRetry: _controller.loadAll,
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= _wideBreakpoint;
                    if (isWide) {
                      return _buildWideLayout(context, constraints.maxWidth);
                    }
                    return _buildCompactLayout(context, constraints.maxWidth);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context, double width) {
    final hPad = AppBreakpoints.horizontalPadding(width);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Padding(
          padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 88),
          child: SmoothEntrance(
            child: Row(
              key: const Key('sleep_wide_layout'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SelfReportDisclosureBanner(),
                        const SizedBox(height: 12),
                        if (_controller.actionError != null) ...[
                          _ActionErrorBanner(
                            message: _controller.actionError!,
                            onDismiss: _controller.clearActionError,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_controller.syncWarning != null) ...[
                          _SyncWarningBanner(
                            message: _controller.syncWarning!,
                            onReload: _controller.loadAll,
                            onDismiss: _controller.clearSyncWarning,
                          ),
                          const SizedBox(height: 12),
                        ],
                        SleepSummaryCard(
                          summary: _controller.weeklySummary,
                          sleepWindow: _controller.sleepWindow,
                          onEditSleepWindow: _openSleepWindowDialog,
                        ),
                        const SizedBox(height: 18),
                        _buildSleepLogsSection(context),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    child: ResponsiveRoutineTimeline(
                      selectedDate: _controller.selectedDate,
                      segments: _controller.segmentsForSelectedDate,
                      conflictWarnings:
                          _controller.windowConflictsForSelectedDate,
                      onPreviousDay: () => _controller.shiftSelectedDate(-1),
                      onNextDay: () => _controller.shiftSelectedDate(1),
                      onSelectToday: () =>
                          _controller.setSelectedDate(_controller.now),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactLayout(BuildContext context, double width) {
    final hPad = AppBreakpoints.horizontalPadding(width);
    return SingleChildScrollView(
      key: const Key('sleep_compact_layout'),
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 96),
      child: SmoothEntrance(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SelfReportDisclosureBanner(),
            const SizedBox(height: 12),
            if (_controller.actionError != null) ...[
              _ActionErrorBanner(
                message: _controller.actionError!,
                onDismiss: _controller.clearActionError,
              ),
              const SizedBox(height: 12),
            ],
            if (_controller.syncWarning != null) ...[
              _SyncWarningBanner(
                message: _controller.syncWarning!,
                onReload: _controller.loadAll,
                onDismiss: _controller.clearSyncWarning,
              ),
              const SizedBox(height: 12),
            ],
            SegmentedButton<_CompactSleepSection>(
              segments: const [
                ButtonSegment<_CompactSleepSection>(
                  value: _CompactSleepSection.logs,
                  icon: Icon(Icons.hotel_outlined, size: 18),
                  label: Text('Nhật ký ngủ'),
                ),
                ButtonSegment<_CompactSleepSection>(
                  value: _CompactSleepSection.timeline,
                  icon: Icon(Icons.view_timeline_outlined, size: 18),
                  label: Text('Lịch sinh hoạt 24h'),
                ),
              ],
              selected: {_compactSection},
              onSelectionChanged: (selection) => setState(() {
                _compactSection = selection.first;
              }),
            ),
            const SizedBox(height: 14),
            SmoothSwitcher(
              duration: AppMotion.fast,
              child: _compactSection == _CompactSleepSection.logs
                  ? Column(
                      key: const ValueKey('compact_sleep_logs'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SleepSummaryCard(
                          summary: _controller.weeklySummary,
                          sleepWindow: _controller.sleepWindow,
                          onEditSleepWindow: _openSleepWindowDialog,
                        ),
                        const SizedBox(height: 18),
                        _buildSleepLogsSection(context),
                      ],
                    )
                  : ResponsiveRoutineTimeline(
                      key: const ValueKey('compact_sleep_timeline'),
                      selectedDate: _controller.selectedDate,
                      segments: _controller.segmentsForSelectedDate,
                      conflictWarnings:
                          _controller.windowConflictsForSelectedDate,
                      onPreviousDay: () => _controller.shiftSelectedDate(-1),
                      onNextDay: () => _controller.shiftSelectedDate(1),
                      onSelectToday: () =>
                          _controller.setSelectedDate(_controller.now),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSleepLogsSection(BuildContext context) {
    final logs = _controller.sleepLogs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          icon: Icons.nights_stay_outlined,
          title: 'Nhật ký giấc ngủ (${logs.length})',
          color: AppColors.featureSleep,
          background: AppColors.featureSleepSoft,
          trailing: _controller.isMutating || _controller.isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
        ),
        const SizedBox(height: 10),
        if (logs.isEmpty)
          _EmptySleepLogsCard(
            onAddLog: () => _openSleepForm(),
            onConfigureWindow: _openSleepWindowDialog,
          )
        else
          ...logs.map(
            (log) => RepaintBoundary(
              key: ValueKey(log.id),
              child: SleepLogCard(
                log: log,
                onEdit: () => _openSleepForm(existing: log),
                onDelete: () => _confirmDeleteLog(log),
              ),
            ),
          ),
      ],
    );
  }
}

class _SelfReportDisclosureBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const AppNoticeBanner(
      icon: Icons.verified_user_outlined,
      tone: AppBannerTone.info,
      message:
          'Nhật ký ngủ chỉ dựa trên giờ ngủ/thức và mức tỉnh táo bạn tự khai báo — '
          'không suy ra giấc ngủ thật từ việc không dùng điện thoại và không ép mốc 22:00 cố định.',
    );
  }
}

class _LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: 'Đang tải dữ liệu nhật ký giấc ngủ và lịch sinh hoạt',
        child: const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIconBadge(
                icon: Icons.bedtime_outlined,
                color: AppColors.featureSleep,
                background: AppColors.featureSleepSoft,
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
              Text('Đang tải nhật ký giấc ngủ và lịch sinh hoạt...'),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Semantics(
            liveRegion: true,
            child: AppSurfaceCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIconBadge(
                    icon: Icons.cloud_off_outlined,
                    color: AppColors.danger,
                    background: AppColors.dangerSoft,
                    size: 52,
                    iconSize: 26,
                    radius: 16,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Không thể tải dữ liệu',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySleepLogsCard extends StatelessWidget {
  final VoidCallback onAddLog;
  final VoidCallback onConfigureWindow;

  const _EmptySleepLogsCard({
    required this.onAddLog,
    required this.onConfigureWindow,
  });

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: Icons.bedtime_outlined,
      title: 'Chưa có nhật ký giấc ngủ nào',
      description:
          'Ghi lại giờ ngủ/thức và mức tỉnh táo theo nhịp sinh hoạt thực tế của bạn '
          '(kể cả ca đêm hoặc ngủ qua nửa đêm).',
      color: AppColors.featureSleep,
      background: AppColors.featureSleepSoft,
      actions: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: onAddLog,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Ghi nhật ký ngủ đầu tiên'),
          ),
          OutlinedButton.icon(
            onPressed: onConfigureWindow,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('Đặt khoảng ngủ mong muốn'),
          ),
        ],
      ),
    );
  }
}

class _ActionErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ActionErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return AppNoticeBanner(
      message: message,
      tone: AppBannerTone.danger,
      liveRegion: true,
      onDismiss: onDismiss,
      dismissTooltip: 'Đóng thông báo lỗi',
    );
  }
}

class _SyncWarningBanner extends StatelessWidget {
  final String message;
  final VoidCallback onReload;
  final VoidCallback onDismiss;

  const _SyncWarningBanner({
    required this.message,
    required this.onReload,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return AppNoticeBanner(
      message: message,
      tone: AppBannerTone.warning,
      icon: Icons.sync_problem_outlined,
      liveRegion: true,
      trailing: TextButton(
        onPressed: onReload,
        child: const Text('Tải lại'),
      ),
      onDismiss: onDismiss,
      dismissTooltip: 'Đóng cảnh báo đồng bộ',
    );
  }
}
