import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/widgets/hci_components.dart';
import '../../../models/shop.dart';
import '../../../models/user.dart';
import '../../../models/volunteer_profile.dart';
import '../../../repositories/auth_repository.dart';
import '../data/admin_management_repository.dart';

class AdminManagementScreen extends StatefulWidget {
  const AdminManagementScreen({
    super.key,
    this.embedded = false,
    this.initialStatusFilter,
    this.initialTabIndex = 0,
    this.repository,
  });

  final bool embedded;
  final String? initialStatusFilter;
  final int initialTabIndex;
  final AdminManagementRepository? repository;

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen> {
  late final AdminManagementRepository _repository =
      widget.repository ?? AdminManagementRepository();
  final _search = TextEditingController();
  late Future<AdminManagementSnapshot> _future;
  String _query = '';
  String? _statusFilter;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
    _future = _repository.load();
  }

  @override
  void didUpdateWidget(AdminManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatusFilter != oldWidget.initialStatusFilter &&
        widget.initialStatusFilter != null) {
      setState(() => _statusFilter = widget.initialStatusFilter);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final next = _repository.load();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } catch (_) {
      _message('Không thể tải lại danh sách.');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Xác nhận'),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// UC-14 A1/A2/E2: yêu cầu nhập lý do (từ chối hoặc khóa tài khoản) từ 5–300 ký tự.
  Future<String?> _askReason(
    String title, {
    required String label,
    required String hint,
    required String confirmLabel,
  }) async {
    var draft = '';
    String? error;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: TextField(
            // Để TextField tự quản lý controller, tránh dispose trước khi hộp thoại đóng xong.
            onChanged: (value) => draft = value,
            maxLines: 3,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(104, 44),
                backgroundColor: AppColors.sosRed,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final text = draft.trim();
                if (text.length < 5) {
                  setDialogState(
                    () => error = 'Vui lòng nhập lý do tối thiểu 5 ký tự',
                  );
                  return;
                }
                Navigator.pop(dialogContext, text);
              },
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _message('Đã cập nhật thành công.');
      await _reload();
    } on AppException catch (e) {
      _message(e.message);
    } catch (_) {
      _message('Không thể cập nhật, vui lòng kiểm tra kết nối mạng.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _execute(
    String title,
    String question,
    Future<void> Function() action,
  ) async {
    if (_busy || !(await _confirm(title, question)) || !mounted) return;
    await _runAction(action);
  }

  Future<void> _reject(
    String title,
    Future<void> Function(String reason) action,
  ) async {
    if (_busy) return;
    final reason = await _askReason(
      title,
      label: 'Lý do từ chối *',
      hint: 'VD: Địa chỉ chưa rõ ràng / ảnh giấy tờ bị mờ',
      confirmLabel: 'Từ chối',
    );
    if (reason == null || !mounted) return;
    await _runAction(() => action(reason));
  }

  Future<void> _banUser(UserModel user) async {
    if (_busy) return;
    final reason = await _askReason(
      'Khóa tài khoản ${user.fullName}',
      label: 'Lý do khóa tài khoản *',
      hint: 'VD: Vi phạm quy định cộng đồng / thông tin không trung thực',
      confirmLabel: 'Khóa tài khoản',
    );
    if (reason == null || !mounted) return;
    await _runAction(
      () => _repository.changeUserStatus(user, 'banned', reason: reason),
    );
  }

  Future<void> _viewIdCard(VolunteerProfile volunteer) async {
    if (_busy) return;
    try {
      final url = await _repository.idCardSignedUrl(volunteer);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Giấy tờ xác minh'),
          content: SizedBox(
            width: 420,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Text('Không hiển thị được giấy tờ.'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } on AppException catch (e) {
      _message(e.message);
    } catch (_) {
      _message('Không xem được giấy tờ, vui lòng thử lại.');
    }
  }

  String _roleLabel(String role) => switch (role) {
    'rider' => 'Khách hàng',
    'owner' => 'Chủ tiệm',
    'volunteer' => 'Tình nguyện viên',
    'admin' => 'Quản trị viên',
    _ => role,
  };

  bool _matchesQuery(Iterable<String> fields) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return fields.any((f) => f.toLowerCase().contains(q));
  }

  bool _matchesStatus(String status) =>
      _statusFilter == null || _statusFilter == status;

  ButtonStyle _approveButtonStyle() => FilledButton.styleFrom(
    minimumSize: const Size(0, 44),
    backgroundColor: AppColors.successDark,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 14),
  );

  ButtonStyle _dangerButtonStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 44),
    backgroundColor: AppColors.dangerBg,
    foregroundColor: AppColors.sosRedDark,
    side: BorderSide(color: AppColors.sosRed.withValues(alpha: 0.42)),
    padding: const EdgeInsets.symmetric(horizontal: 14),
  );

  ButtonStyle _neutralButtonStyle() => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 44),
    backgroundColor: AppColors.surface,
    foregroundColor: AppColors.inkPrimary,
    side: const BorderSide(color: AppColors.borderStrong),
    padding: const EdgeInsets.symmetric(horizontal: 14),
  );

  Widget _infoLine(IconData icon, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.inkPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    const filters = [
      (label: 'Tất cả', value: null, activeColor: AppColors.primary),
      (label: 'Chờ duyệt', value: 'pending', activeColor: AppColors.warningDark),
      (label: 'Đã duyệt', value: 'approved', activeColor: AppColors.successDark),
      (label: 'Bị từ chối', value: 'rejected', activeColor: AppColors.sosRed),
      (label: 'Đã khóa', value: 'banned', activeColor: AppColors.navyDeep),
    ];
    final hasFilter = _query.trim().isNotEmpty || _statusFilter != null;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.inkPrimary,
            ),
            decoration: InputDecoration(
              fillColor: AppColors.surfaceChip,
              hintText: 'Tìm theo tên, email, SĐT...',
              hintStyle: const TextStyle(
                color: AppColors.inkSecondary,
                fontSize: 13.5,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Xóa từ khóa',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.inkSecondary,
                      ),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _statusFilter == item.value
                              ? Colors.white
                              : AppColors.inkPrimary,
                        ),
                      ),
                      selected: _statusFilter == item.value,
                      showCheckmark: false,
                      backgroundColor: AppColors.surfaceChip,
                      selectedColor: item.activeColor,
                      side: BorderSide(
                        color: _statusFilter == item.value
                            ? item.activeColor
                            : AppColors.borderStrong,
                        width: _statusFilter == item.value ? 1.4 : 1.15,
                      ),
                      onSelected: (_) =>
                          setState(() => _statusFilter = item.value),
                    ),
                  ),
                if (hasFilter)
                  ActionChip(
                    avatar: const Icon(
                      Icons.restart_alt_rounded,
                      size: 16,
                      color: AppColors.sosRedDark,
                    ),
                    label: const Text(
                      'Xóa lọc',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sosRedDark,
                      ),
                    ),
                    backgroundColor: AppColors.dangerBg,
                    side: BorderSide(
                      color: AppColors.sosRed.withValues(alpha: 0.35),
                    ),
                    onPressed: () {
                      _search.clear();
                      setState(() {
                        _query = '';
                        _statusFilter = null;
                      });
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _userCard(UserModel user) {
    final banned = user.status == 'banned';
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.infoBg,
                  child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName.trim().substring(0, 1).toUpperCase()
                        : '?',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navyBrand,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _roleLabel(user.role),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                buildStatusBadge(user.status),
              ],
            ),
            const SizedBox(height: 12),
            _infoLine(Icons.email_outlined, user.email, AppColors.primary),
            _infoLine(Icons.phone_outlined, user.phone, AppColors.successDark),
            if (banned && (user.banReason?.trim().isNotEmpty ?? false)) ...[
              const SizedBox(height: 6),
              FeedbackBanner(
                message: 'Lý do khóa: ${user.banReason}',
                tone: FeedbackTone.error,
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                style: user.role == 'admin' || banned
                    ? _neutralButtonStyle()
                    : _dangerButtonStyle(),
                onPressed: _busy || user.role == 'admin'
                    ? null
                    : () => banned
                        ? _execute(
                            'Mở khóa tài khoản?',
                            'Mở khóa tài khoản ${user.fullName} và khôi phục tiệm/hồ sơ liên quan.',
                            () => _repository.changeUserStatus(user, 'active'),
                          )
                        : _banUser(user),
                icon: Icon(
                  banned ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                  size: 18,
                ),
                label: Text(
                  user.role == 'admin'
                      ? 'Tài khoản Admin'
                      : banned
                      ? 'Mở khóa'
                      : 'Khóa',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopCard(Shop shop) {
    final status = shop.status;
    final theme = Theme.of(context);
    final isGas = shop.category == 'gas_station';
    final accent = isGas ? AppColors.primary : AppColors.motoOrangeDark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.25)),
                  ),
                  child: Icon(
                    isGas
                        ? Icons.local_gas_station_rounded
                        : Icons.build_rounded,
                    size: 19,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isGas ? 'Cây xăng' : 'Tiệm sửa xe',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            _infoLine(Icons.location_on_outlined, shop.address, AppColors.sosRed),
            _infoLine(Icons.phone_outlined, shop.phone, AppColors.successDark),
            if (shop.rejectionReason?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: 6),
              FeedbackBanner(
                message: 'Lý do từ chối: ${shop.rejectionReason}',
                tone: FeedbackTone.error,
              ),
            ],
            if (shop.imageUrl != null && shop.imageUrl!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    shop.imageUrl!,
                    height: 140,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Text('Không tải được ảnh mặt tiền.'),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (status != 'approved')
                  FilledButton.icon(
                    style: _approveButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _execute(
                            'Duyệt tiệm?',
                            shop.name,
                            () =>
                                _repository.changeShopStatus(shop, 'approved'),
                          ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Phê duyệt'),
                  ),
                if (status == 'pending')
                  OutlinedButton.icon(
                    style: _dangerButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _reject(
                            'Từ chối tiệm "${shop.name}"',
                            (reason) => _repository.changeShopStatus(
                              shop,
                              'rejected',
                              rejectionReason: reason,
                            ),
                          ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Từ chối'),
                  ),
                if (status == 'approved' || status == 'rejected')
                  OutlinedButton.icon(
                    style: _dangerButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _execute(
                            'Khóa tiệm?',
                            shop.name,
                            () => _repository.changeShopStatus(shop, 'banned'),
                          ),
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: const Text('Khóa tiệm'),
                  ),
                if (status == 'banned')
                  OutlinedButton.icon(
                    style: _neutralButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _execute(
                            'Khôi phục hồ sơ?',
                            'Hồ sơ sẽ quay về trạng thái chờ duyệt.',
                            () => _repository.changeShopStatus(shop, 'pending'),
                          ),
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Khôi phục'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _volunteerCard(
    VolunteerProfile volunteer,
    Map<String, UserModel> userById,
  ) {
    final status = volunteer.status;
    final user = userById[volunteer.userId];
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.successDark.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Icon(
                    Icons.volunteer_activism_rounded,
                    size: 19,
                    color: AppColors.successDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'TNV (${volunteer.phone})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (user != null)
                        Text(user.email, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                buildStatusBadge(status),
              ],
            ),
            const SizedBox(height: 12),
            _infoLine(
              Icons.phone_outlined,
              'SĐT: ${volunteer.phone}',
              AppColors.successDark,
            ),
            _infoLine(
              Icons.build_outlined,
              'Kỹ năng: ${volunteer.skills.join(', ')}',
              AppColors.motoOrangeDark,
            ),
            if (volunteer.tools?.trim().isNotEmpty ?? false)
              _infoLine(
                Icons.handyman_outlined,
                'Dụng cụ: ${volunteer.tools}',
                AppColors.navyBrand,
              ),
            _infoLine(
              Icons.radar_rounded,
              'Bán kính: ${volunteer.serviceRadiusKm} km · Đã hỗ trợ: ${volunteer.completedCount} ca',
              AppColors.primary,
            ),
            if (volunteer.rejectionReason?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: 6),
              FeedbackBanner(
                message: 'Lý do từ chối: ${volunteer.rejectionReason}',
                tone: FeedbackTone.error,
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: _neutralButtonStyle(),
                  onPressed: _busy ? null : () => _viewIdCard(volunteer),
                  icon: const Icon(Icons.badge_outlined, size: 18),
                  label: const Text('Xem giấy tờ'),
                ),
                if (status != 'approved')
                  FilledButton.icon(
                    style: _approveButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _execute(
                            'Duyệt tình nguyện viên?',
                            user?.fullName ?? volunteer.phone,
                            () => _repository.changeVolunteerStatus(
                              volunteer,
                              'approved',
                            ),
                          ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Phê duyệt'),
                  ),
                if (status == 'pending')
                  OutlinedButton.icon(
                    style: _dangerButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _reject(
                            'Từ chối hồ sơ TNV',
                            (reason) => _repository.changeVolunteerStatus(
                              volunteer,
                              'rejected',
                              rejectionReason: reason,
                            ),
                          ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Từ chối'),
                  ),
                if (status == 'approved' || status == 'rejected')
                  OutlinedButton.icon(
                    style: _dangerButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _execute(
                            'Khóa tình nguyện viên?',
                            user?.fullName ?? volunteer.phone,
                            () => _repository.changeVolunteerStatus(
                              volunteer,
                              'banned',
                            ),
                          ),
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: const Text('Khóa'),
                  ),
                if (status == 'banned')
                  OutlinedButton.icon(
                    style: _neutralButtonStyle(),
                    onPressed: _busy
                        ? null
                        : () => _execute(
                            'Khôi phục hồ sơ?',
                            'Hồ sơ quay về chờ duyệt.',
                            () => _repository.changeVolunteerStatus(
                              volunteer,
                              'pending',
                            ),
                          ),
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Khôi phục'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabItems<T>(List<T> items, Widget Function(T) builder) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: items.isEmpty
            ? [
                const SizedBox(height: 36),
                const EmptyStateCard(
                  icon: Icons.inbox_outlined,
                  title: 'Không có dữ liệu',
                  message: 'Thử thay đổi bộ lọc hoặc từ khóa tìm kiếm.',
                ),
              ]
            : items.map(builder).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabBar = const TabBar(
      tabs: [
        Tab(text: 'Tiệm'),
        Tab(text: 'TNV'),
        Tab(text: 'Tài khoản'),
      ],
    );

    final body = Column(
      children: [
        if (widget.embedded)
          Material(color: AppColors.surface, child: tabBar),
        _filterBar(),
        if (_busy) const LinearProgressIndicator(minHeight: 2.5),
        Expanded(
          child: FutureBuilder<AdminManagementSnapshot>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return EmptyStateCard(
                  icon: Icons.wifi_off_rounded,
                  title: 'Không tải được dữ liệu',
                  message: '${snapshot.error}',
                  accentColor: AppColors.warningDark,
                  action: FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Thử lại'),
                  ),
                );
              }
              final data = snapshot.data!;
              final userById = {for (final u in data.users) u.id: u};

              final shops = data.shops
                  .where(
                    (s) =>
                        _matchesStatus(s.status) &&
                        _matchesQuery([s.name, s.address, s.phone]),
                  )
                  .toList();
              final volunteers = data.volunteers
                  .where((v) {
                    final u = userById[v.userId];
                    return _matchesStatus(v.status) &&
                        _matchesQuery([
                          v.phone,
                          u?.fullName ?? '',
                          u?.email ?? '',
                        ]);
                  })
                  .toList();
              final users = data.users
                  .where((u) {
                    final statusOk = _statusFilter == null ||
                        (_statusFilter == 'banned'
                            ? u.status == 'banned'
                            : u.status == 'active');
                    return statusOk &&
                        _matchesQuery([u.fullName, u.email, u.phone, u.role]);
                  })
                  .toList();

              return TabBarView(
                children: [
                  _tabItems(shops, _shopCard),
                  _tabItems(volunteers, (v) => _volunteerCard(v, userById)),
                  _tabItems(users, _userCard),
                ],
              );
            },
          ),
        ),
      ],
    );

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTabIndex,
      child: widget.embedded
          ? body
          : Scaffold(
              appBar: AppBar(
                title: const Text('UC-14: Quản lý hệ thống'),
                actions: [
                  IconButton(
                    onPressed: _busy ? null : _reload,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
                bottom: tabBar,
              ),
              body: body,
            ),
    );
  }
}
