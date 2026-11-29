import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../shop_filter.dart';

/// Bộ lọc tìm kiếm, bán kính và sắp xếp tiệm sửa xe & cây xăng (UC-03).
/// Tách 2 hàng ngữ nghĩa (Loại + Mở cửa / Bán kính + Sắp xếp) theo Luật Hick
/// với độ tương phản chữ đạt WCAG 2.1 AA (>= 4.5:1) trên nền mobile.
class ShopFilterBar extends StatefulWidget {
  const ShopFilterBar({
    super.key,
    required this.searchQuery,
    required this.selectedCategory,
    required this.selectedRadiusMeters,
    required this.isOpenOnly,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onRadiusChanged,
    required this.onOpenOnlyChanged,
    this.selectedSort = ShopSort.nearest,
    this.onSortChanged,
    this.resultCount,
    this.onResetFilters,
  });

  final String searchQuery;
  final String? selectedCategory; // null = Tất cả, 'repair_shop', 'gas_station'
  final int selectedRadiusMeters;
  final bool isOpenOnly;
  final ShopSort selectedSort;
  final int? resultCount;

  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<int> onRadiusChanged;
  final ValueChanged<bool> onOpenOnlyChanged;
  final ValueChanged<ShopSort>? onSortChanged;
  final VoidCallback? onResetFilters;

  @override
  State<ShopFilterBar> createState() => _ShopFilterBarState();
}

class _ShopFilterBarState extends State<ShopFilterBar> {
  late final _controller = TextEditingController(text: widget.searchQuery);

  bool get _hasActiveFilters =>
      widget.searchQuery.trim().isNotEmpty ||
      widget.selectedCategory != null ||
      widget.selectedRadiusMeters != 3000 ||
      widget.isOpenOnly ||
      widget.selectedSort != ShopSort.nearest;

  @override
  void didUpdateWidget(ShopFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.searchQuery,
        selection: TextSelection.collapsed(offset: widget.searchQuery.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyDeep.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ô tìm kiếm theo tên tiệm, chủ tiệm hoặc đường
          TextField(
            controller: _controller,
            onChanged: widget.onSearchChanged,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.inkPrimary,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surfaceChip,
              hintText: 'Tìm tên tiệm, chủ tiệm, tên đường...',
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: AppColors.inkSecondary,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              suffixIcon: widget.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Xóa tìm kiếm',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.inkSecondary,
                      ),
                      onPressed: () {
                        _controller.clear();
                        widget.onSearchChanged('');
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.borderStrong),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.borderStrong),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Hàng 1: Nhóm lọc chính (Danh mục + Trạng thái mở cửa) hiển thị trực diện trên mobile
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCategoryChip(
                  label: 'Tất cả',
                  category: null,
                  icon: Icons.apps_rounded,
                  activeColor: AppColors.primary,
                ),
                const SizedBox(width: 6),
                _buildCategoryChip(
                  label: 'Tiệm sửa xe',
                  category: 'repair_shop',
                  icon: Icons.build_rounded,
                  activeColor: AppColors.motoOrangeDark,
                ),
                const SizedBox(width: 6),
                _buildCategoryChip(
                  label: 'Cây xăng',
                  category: 'gas_station',
                  icon: Icons.local_gas_station_rounded,
                  activeColor: AppColors.navyBrand,
                ),
                const SizedBox(width: 6),
                FilterChip(
                  avatar: Icon(
                    Icons.access_time_filled_rounded,
                    size: 15,
                    color: widget.isOpenOnly
                        ? Colors.white
                        : AppColors.successDark,
                  ),
                  label: Text(
                    'Đang mở',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: widget.isOpenOnly
                          ? Colors.white
                          : AppColors.inkPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  selected: widget.isOpenOnly,
                  showCheckmark: false,
                  backgroundColor: AppColors.surfaceChip,
                  selectedColor: AppColors.successDark,
                  side: BorderSide(
                    color: widget.isOpenOnly
                        ? AppColors.successDark
                        : AppColors.borderStrong,
                    width: widget.isOpenOnly ? 1.4 : 1.1,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  onSelected: widget.onOpenOnlyChanged,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Hàng 2: Bán kính, Sắp xếp, số kết quả (Nielsen #1) & nút Đặt lại (Nielsen #3)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (widget.resultCount != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      '${widget.resultCount} địa điểm',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyDeep,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                ...[1000, 3000, 5000, 10000].map((radius) {
                  final isSelected = widget.selectedRadiusMeters == radius;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        '${radius ~/ 1000} km',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : AppColors.inkPrimary,
                        ),
                      ),
                      selected: isSelected,
                      showCheckmark: false,
                      onSelected: (_) => widget.onRadiusChanged(radius),
                      backgroundColor: AppColors.surfaceChip,
                      selectedColor: AppColors.navyBrand,
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.navyBrand
                            : AppColors.borderStrong,
                        width: isSelected ? 1.4 : 1.1,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  );
                }),
                if (widget.onSortChanged != null) ...[
                  const SizedBox(width: 2),
                  Container(
                    height: 18,
                    width: 1,
                    color: AppColors.borderStrong,
                  ),
                  const SizedBox(width: 8),
                  _buildSortChip(
                    label: 'Gần nhất',
                    sort: ShopSort.nearest,
                    icon: Icons.near_me_rounded,
                  ),
                  const SizedBox(width: 6),
                  _buildSortChip(
                    label: 'Đánh giá cao',
                    sort: ShopSort.highestRated,
                    icon: Icons.star_rounded,
                  ),
                ],
                if (_hasActiveFilters && widget.onResetFilters != null) ...[
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Icon(
                      Icons.restart_alt_rounded,
                      size: 15,
                      color: AppColors.sosRedDark,
                    ),
                    label: const Text(
                      'Đặt lại',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.sosRedDark,
                      ),
                    ),
                    backgroundColor: AppColors.dangerBg,
                    side: BorderSide(
                      color: AppColors.sosRed.withValues(alpha: 0.35),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onResetFilters,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required String? category,
    required IconData icon,
    required Color activeColor,
  }) {
    final isSelected = widget.selectedCategory == category;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 15,
        color: isSelected ? Colors.white : activeColor,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          color: isSelected ? Colors.white : AppColors.inkPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => widget.onCategoryChanged(category),
      backgroundColor: AppColors.surfaceChip,
      selectedColor: activeColor,
      side: BorderSide(
        color: isSelected ? activeColor : AppColors.borderStrong,
        width: isSelected ? 1.4 : 1.1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildSortChip({
    required String label,
    required ShopSort sort,
    required IconData icon,
  }) {
    final isSelected = widget.selectedSort == sort;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 15,
        color: isSelected ? Colors.white : AppColors.warningDark,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          color: isSelected ? Colors.white : AppColors.inkPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => widget.onSortChanged?.call(sort),
      backgroundColor: AppColors.surfaceChip,
      selectedColor: AppColors.navyBrand,
      side: BorderSide(
        color: isSelected ? AppColors.navyBrand : AppColors.borderStrong,
        width: isSelected ? 1.4 : 1.1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      visualDensity: VisualDensity.compact,
    );
  }
}
