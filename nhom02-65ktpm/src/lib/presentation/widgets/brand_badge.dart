import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import 'bowl_mascot.dart';

/// Biểu tượng ứng dụng: chiếc bát trên nền vàng nghệ.
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key, this.size = 104});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.turmeric,
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: BowlMascot(size: size * 0.8),
      );
}

/// Màn hình chờ khi khôi phục phiên, nối tiếp màn hình khởi động của Android.
class BrandLoading extends StatelessWidget {
  const BrandLoading({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.turmeric,
        body: Center(
          child: Semantics(
            label: 'Đang mở ${AppConstants.appName}',
            child: const BowlMascot(size: 168),
          ),
        ),
      );
}
