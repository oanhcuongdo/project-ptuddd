import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../models/review.dart';

/// Widget hiển thị 1 bình luận / đánh giá (UC-04 & UC-08).
class ReviewListItem extends StatelessWidget {
  const ReviewListItem({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final rawName = review.riderName?.trim() ?? '';
    final displayName = rawName.isNotEmpty ? rawName : 'Khách hàng';
    final initial = rawName.isNotEmpty ? rawName.substring(0, 1).toUpperCase() : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.infoBg,
                child: initial != null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(
                        Icons.person_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  return Icon(
                    index < review.rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 18,
                    color: AppColors.warning,
                  );
                }),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Text(
                review.comment!,
                style: const TextStyle(
                  color: AppColors.inkPrimary,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
            ),
          ],
          if (review.createdAt != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: Text(
                _formatDate(review.createdAt!),
                style: const TextStyle(
                  color: AppColors.inkSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }
}
