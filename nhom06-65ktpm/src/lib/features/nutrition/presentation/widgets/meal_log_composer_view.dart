import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../../../recommendations/domain/entities/recommendation_profile.dart';
import '../../domain/entities/meal_label_suggestion.dart';
import '../../domain/entities/meal_log.dart';
import '../../domain/entities/meal_photo_attachment.dart';
import '../../domain/entities/meal_photo_policy.dart';
import '../../domain/entities/meal_suggestion_session.dart';
import '../../domain/usecases/meal_nutrition_usecase.dart';

/// Màn hình/widget ghi nhật ký bữa ăn độc lập (không chỉnh `main.dart`):
/// - Gợi ý & đổi món theo hồ sơ người dùng từ module `recommendations`.
/// - Cho người dùng tự sửa và xác nhận tên món ăn thực tế.
/// - Chụp/chọn ảnh, kiểm tra định dạng/kích thước, nén & xóa EXIF ngay ở client.
/// - Fallback nhập tay khi từ chối quyền/ảnh lỗi và giữ nhật ký + ảnh chờ khi mất mạng.
class MealLogComposerView extends StatefulWidget {
  final String ownerUid;
  final RecommendationProfile profile;
  final MealNutritionUseCase useCase;
  final String mealType;
  final String? initialMealName;
  final bool aiPhotoLabelConsentGranted;
  final Future<bool> Function()? syncLogs;

  const MealLogComposerView({
    super.key,
    required this.ownerUid,
    required this.profile,
    required this.useCase,
    this.mealType = 'lunch',
    this.initialMealName,
    this.aiPhotoLabelConsentGranted = false,
    this.syncLogs,
  });

  @override
  State<MealLogComposerView> createState() => _MealLogComposerViewState();
}

class _MealLogComposerViewState extends State<MealLogComposerView> {
  final _formKey = GlobalKey<FormState>();
  late final _mealNameController = TextEditingController(
    text: widget.initialMealName,
  );
  final _noteController = TextEditingController();

  MealSuggestionSession? _session;
  PreparedMealPhoto? _preparedPhoto;
  MealLabelSuggestionResult? _optionalLabelResult;
  List<MealLog> _history = const [];
  int _pendingPhotoCount = 0;
  bool _loading = true;
  bool _saving = false;
  bool _picking = false;
  bool _historyUnavailable = false;
  int _loadGeneration = 0;
  int _historyRequest = 0;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didUpdateWidget(covariant MealLogComposerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ownerUid != widget.ownerUid ||
        oldWidget.mealType != widget.mealType ||
        oldWidget.initialMealName != widget.initialMealName ||
        oldWidget.profile != widget.profile) {
      _mealNameController.text = widget.initialMealName ?? '';
      _noteController.clear();
      _preparedPhoto = null;
      _optionalLabelResult = null;
      _statusMessage = null;
      _history = const [];
      _pendingPhotoCount = 0;
      _historyUnavailable = false;
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _mealNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final generation = ++_loadGeneration;
    setState(() => _loading = true);
    final session = await widget.useCase.loadSuggestions(
      profile: widget.profile,
      mealType: widget.mealType,
    );
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _session = session;
      _loading = false;
      final current = session.currentOption;
      if (current != null && _mealNameController.text.trim().isEmpty) {
        _mealNameController.text = current.item.name;
      }
    });
    await _refreshHistory();
  }

  Future<void> _refreshHistory() async {
    final generation = _loadGeneration;
    final request = ++_historyRequest;
    final owner = widget.ownerUid;
    try {
      final history = await widget.useCase.getMealHistory(ownerUid: owner);
      final pendingCount = await widget.useCase.countPendingPhotos(
        ownerUid: owner,
      );
      if (!mounted ||
          generation != _loadGeneration ||
          request != _historyRequest) {
        return;
      }
      setState(() {
        _history = history;
        _pendingPhotoCount = pendingCount;
        _historyUnavailable = false;
      });
    } catch (_) {
      if (mounted &&
          generation == _loadGeneration &&
          request == _historyRequest) {
        setState(() => _historyUnavailable = true);
      }
    }
  }

  void _swapMeal() {
    final currentSession = _session;
    if (currentSession == null || !currentSession.canSwap) return;
    final nextSession = widget.useCase.swapSuggestion(currentSession);
    setState(() {
      _session = nextSession;
      final option = nextSession.currentOption;
      if (option != null) {
        _mealNameController.text = option.item.name;
      }
    });
  }

  Future<void> _pickPhoto(MealPhotoSource source) async {
    if (_picking || _saving) return;
    final generation = _loadGeneration;
    setState(() => _picking = true);
    final outcome = await widget.useCase.pickAndPreparePhoto(source);
    if (!mounted) return;
    setState(() => _picking = false);
    if (generation != _loadGeneration || outcome.cancelled) return;
    if (!outcome.hasPhoto) {
      setState(() {
        _preparedPhoto = null;
        _optionalLabelResult = null;
        _statusMessage = outcome.userMessage;
      });
      return;
    }

    final prepared = outcome.preparedPhoto!;
    setState(() {
      _preparedPhoto = prepared;
      _optionalLabelResult = null;
      _statusMessage = null;
    });

    // AI chỉ là phần mở rộng không chặn luồng cốt lõi; không tự ghi đè tên món người dùng.
    final labelResult = await widget.useCase
        .requestOptionalPhotoLabelSuggestions(
          ownerUid: widget.ownerUid,
          photo: prepared,
          aiConsentGranted: widget.aiPhotoLabelConsentGranted,
        );
    if (!mounted || _preparedPhoto != prepared) return;
    setState(() {
      _optionalLabelResult = labelResult;
    });
  }

  Future<bool> _syncLogs() async =>
      await (widget.syncLogs?.call() ?? Future.value(true));

  Future<void> _retryPendingPhotos() async {
    if (_saving || _picking) return;
    final generation = _loadGeneration;
    setState(() => _saving = true);
    try {
      final logsSynced = await _syncLogs();
      if (!mounted || generation != _loadGeneration) return;
      if (!logsSynced) {
        setState(() {
          _statusMessage =
              'Nhật ký vẫn lưu trên thiết bị. Hãy thử đồng bộ lại sau.';
        });
        return;
      }
      final report = await widget.useCase.retryPendingPhotoUploadsDetailed(
        ownerUid: widget.ownerUid,
      );
      if (!mounted || generation != _loadGeneration) return;
      final syncedAttachments = report.uploadedCount == 0 || await _syncLogs();
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _statusMessage = !syncedAttachments
            ? '${report.userMessage} Nhật ký vẫn chờ đồng bộ.'
            : _pendingPhotoCount == 0 && widget.syncLogs != null
            ? 'Đã đồng bộ nhật ký bữa ăn.'
            : report.userMessage;
      });
      await _refreshHistory();
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => _statusMessage = 'Chưa thể đồng bộ. Hãy thử lại sau.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveMealLog() async {
    if (_saving || _picking || !_formKey.currentState!.validate()) return;
    final generation = _loadGeneration;
    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      final currentOption = _session?.currentOption?.item;
      final confirmedName = _mealNameController.text.trim();
      final matchedCatalog =
          currentOption != null && confirmedName == currentOption.name
          ? currentOption
          : null;

      final result = await widget.useCase.saveMealLogResilient(
        ownerUid: widget.ownerUid,
        confirmedMealName: confirmedName,
        mealType: widget.mealType,
        selectedCatalogMeal: matchedCatalog,
        preparedPhoto: _preparedPhoto,
        note: _noteController.text,
      );
      if (!mounted || generation != _loadGeneration) return;
      final synced = await _syncLogs();
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _preparedPhoto = null;
        _optionalLabelResult = null;
        _noteController.clear();
        _statusMessage = synced
            ? result.userMessage
            : '${result.userMessage} Nhật ký còn lưu trên thiết bị để đồng bộ sau.';
      });
      await _refreshHistory();
    } on MealPhotoException catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _statusMessage = error.message;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _statusMessage =
            'Không thể hoàn tất thao tác. Vui lòng thử lưu lại nhật ký.';
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final session = _session;
    final currentOption = session?.currentOption;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 740;
        final hPad = AppBreakpoints.horizontalPadding(constraints.maxWidth);

        final suggestionCard = _buildSuggestionSection(
          theme,
          session,
          currentOption,
        );
        final formCard = _buildComposerFormCard(theme);
        final historyColumn = _buildHistorySection(theme);

        return ListView(
          padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: SmoothEntrance(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppNoticeBanner(
                        tone: AppBannerTone.info,
                        icon: Icons.verified_user_outlined,
                        message: MealLabelSuggestionResult.photoSafetyDisclaimer,
                      ),
                      const SizedBox(height: 12),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: suggestionCard),
                            const SizedBox(width: 16),
                            Expanded(flex: 6, child: formCard),
                          ],
                        )
                      else ...[
                        suggestionCard,
                        const SizedBox(height: 12),
                        formCard,
                      ],
                      const SizedBox(height: 18),
                      historyColumn,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSuggestionSection(
    ThemeData theme,
    MealSuggestionSession? session,
    dynamic currentOption,
  ) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(12),
      borderColor: AppColors.featureNutrition.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader(
            icon: Icons.auto_awesome_outlined,
            title: 'Gợi ý món ăn theo hồ sơ',
            color: AppColors.featureNutrition,
            background: AppColors.featureNutritionSoft,
          ),
          const SizedBox(height: 8),
          if (currentOption == null)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: Text(
                session?.result.emptyReason ??
                    'Không có món gợi ý phù hợp. Bạn có thể tự nhập tên món bên dưới.',
                style: theme.textTheme.bodySmall,
              ),
            )
          else
            SmoothSwitcher(
              duration: AppMotion.fast,
              child: Container(
                key: ValueKey(currentOption.item.slug),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.featureNutritionSoft.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(
                    color: AppColors.featureNutrition.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.restaurant_menu_rounded,
                          size: 17,
                          color: AppColors.featureNutrition,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            currentOption.item.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currentOption.explanation,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currentOption.conditionsSummary,
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          onPressed: session!.canSwap ? _swapMeal : null,
                          icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                          label: const Text('Đổi món khác'),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            _mealNameController.text = currentOption.item.name;
                          },
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Dùng tên gợi ý'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildComposerFormCard(ThemeData theme) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _mealNameController,
              decoration: const InputDecoration(
                labelText: 'Tên món bạn xác nhận đã ăn',
                hintText: 'Nhập hoặc chỉnh tên món thực tế',
                isDense: true,
                prefixIcon: Icon(Icons.restaurant_rounded, size: 19),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập tên món bạn xác nhận.';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Ghi chú bữa ăn (tùy chọn)',
                isDense: true,
                prefixIcon: Icon(Icons.notes_rounded, size: 19),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: _saving || _picking
                      ? null
                      : () => _pickPhoto(MealPhotoSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 17),
                  label: const Text('Chụp ảnh bữa ăn'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  onPressed: _saving || _picking
                      ? null
                      : () => _pickPhoto(MealPhotoSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 17),
                  label: const Text('Chọn từ thư viện'),
                ),
              ],
            ),
            AnimatedSize(
              duration: AppMotion.fast,
              curve: AppMotion.standard,
              child: _preparedPhoto != null
                  ? _buildAttachedPhotoSection(theme, _preparedPhoto!)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving || _picking ? null : _saveMealLog,
              icon: _saving
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(_saving ? 'Đang lưu...' : 'Lưu nhật ký bữa ăn'),
            ),
            if (_pendingPhotoCount > 0 || widget.syncLogs != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _saving || _picking ? null : _retryPendingPhotos,
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  _pendingPhotoCount > 0
                      ? 'Thử đồng bộ $_pendingPhotoCount ảnh đang chờ'
                      : 'Đồng bộ nhật ký',
                ),
              ),
            ],
            if (_statusMessage case final message?) ...[
              const SizedBox(height: 12),
              AppNoticeBanner(
                message: message,
                tone: message.startsWith('Đã ')
                    ? AppBannerTone.success
                    : AppBannerTone.warning,
                liveRegion: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAttachedPhotoSection(ThemeData theme, PreparedMealPhoto photo) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                const AppIconBadge(
                  icon: Icons.photo_camera_back_outlined,
                  color: AppColors.primary,
                  background: AppColors.primarySoft,
                  size: 38,
                  iconSize: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ảnh đính kèm: ${photo.fileName}',
                        style: theme.textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${photo.source == MealPhotoSource.camera ? 'Camera' : 'Thư viện'} • ${photo.sizeBytes} bytes • Đã xóa EXIF',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          _preparedPhoto = null;
                          _optionalLabelResult = null;
                        }),
                  child: const Text('Bỏ ảnh'),
                ),
              ],
            ),
          ),
          if (_optionalLabelResult case final labelResult?
              when labelResult.hasCandidates) ...[
            const SizedBox(height: 8),
            Text(
              labelResult.userNotice,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: labelResult.candidateLabels
                  .map(
                    (label) => ActionChip(
                      avatar: const Icon(Icons.auto_awesome, size: 15),
                      label: Text(label),
                      onPressed: _saving
                          ? null
                          : () {
                              setState(() {
                                _mealNameController.text = label;
                              });
                            },
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistorySection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          icon: Icons.history_rounded,
          title: 'Nhật ký bữa ăn đã ghi (${_history.length})',
          color: AppColors.featureNutrition,
          background: AppColors.featureNutritionSoft,
        ),
        const SizedBox(height: 10),
        if (_historyUnavailable)
          AppSurfaceCard(
            child: Column(
              children: [
                TextButton.icon(
                  onPressed: _refreshHistory,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Không thể tải nhật ký. Thử lại'),
                ),
              ],
            ),
          )
        else if (_history.isEmpty)
          const AppEmptyState(
            icon: Icons.restaurant_menu_rounded,
            title: 'Chưa có nhật ký bữa ăn nào.',
            description:
                'Xác nhận tên món ăn ở biểu mẫu để bắt đầu lưu nhật ký dinh dưỡng.',
            color: AppColors.featureNutrition,
            background: AppColors.featureNutritionSoft,
          )
        else
          for (final log in _history)
            RepaintBoundary(
              key: ValueKey(log.id),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppSurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    AppIconBadge(
                      icon: log.hasPhoto
                          ? Icons.photo_outlined
                          : log.photoUploadStatus ==
                                MealPhotoUploadStatus.pendingLocal
                          ? Icons.cloud_upload_outlined
                          : Icons.restaurant_rounded,
                      color: log.hasPhoto
                          ? AppColors.success
                          : log.photoUploadStatus ==
                                MealPhotoUploadStatus.pendingLocal
                          ? AppColors.warning
                          : AppColors.featureNutrition,
                      background: log.hasPhoto
                          ? AppColors.successSoft
                          : log.photoUploadStatus ==
                                MealPhotoUploadStatus.pendingLocal
                          ? AppColors.warningSoft
                          : AppColors.featureNutritionSoft,
                      size: 40,
                      iconSize: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.mealName,
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _subtitleForLog(log),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (log.hasPhoto)
                      IconButton(
                        tooltip: 'Xem ảnh bữa ăn',
                        onPressed: () => _viewPhoto(log),
                        icon: const Icon(
                          Icons.image_outlined,
                          color: AppColors.featureNutrition,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ),
      ],
    );
  }

  void _viewPhoto(MealLog log) {
    final url = widget.useCase.photoStorage.createShortLivedSignedUrl(
      ownerUid: widget.ownerUid,
      storagePath: log.imagePath!,
    );
    showDialog<void>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const AppIconBadge(
              icon: Icons.image_outlined,
              color: AppColors.featureNutrition,
              background: AppColors.featureNutritionSoft,
              size: 34,
              iconSize: 18,
              radius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(log.mealName, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        content: SizedBox(
          width: 360,
          height: 280,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: FutureBuilder<String?>(
              future: url,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final imageUrl = snapshot.data;
                if (imageUrl == null) {
                  return const Center(
                    child: Text('Không thể mở ảnh riêng tư.'),
                  );
                }
                return Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  semanticLabel: 'Ảnh bữa ăn',
                  errorBuilder: (context, error, stackTrace) =>
                      const Center(child: Text('Không thể tải ảnh riêng tư.')),
                );
              },
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  static String _subtitleForLog(MealLog log) {
    if (log.hasPhoto) {
      return 'Có ảnh riêng tư';
    }
    if (log.photoUploadStatus == MealPhotoUploadStatus.pendingLocal) {
      return 'Đã lưu cục bộ • Ảnh đang chờ đồng bộ khi có mạng';
    }
    if (log.photoUploadStatus == MealPhotoUploadStatus.failed) {
      return 'Ảnh chưa được lưu';
    }
    return 'Ghi nhận nhập tay (không có ảnh)';
  }
}
