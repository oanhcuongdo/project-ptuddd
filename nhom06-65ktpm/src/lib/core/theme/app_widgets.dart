import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Điểm gãy và tiện ích responsive cho màn hình nhỏ (điện thoại), trung bình (tablet) và rộng (web/desktop).
abstract final class AppBreakpoints {
  static const double medium = 600;
  static const double wide = 840;
  static const double expanded = 1120;

  static double horizontalPadding(double width) {
    if (width >= expanded) return 28;
    if (width >= medium) return 20;
    return 16;
  }
}

/// Bao nội dung với độ rộng tối đa hợp lý và căn giữa trên màn hình lớn.
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 1080,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = AppBreakpoints.horizontalPadding(width);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? EdgeInsets.symmetric(horizontal: horizontal),
          child: child,
        ),
      ),
    );
  }
}

/// Hiệu ứng xuất hiện nhẹ nhàng chạy một lần duy nhất khi mount, được cô lập RepaintBoundary để tối ưu hiệu suất.
class SmoothEntrance extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double offsetY;

  const SmoothEntrance({
    super.key,
    required this.child,
    this.duration = AppMotion.medium,
    this.offsetY = 8,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return child;

    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        curve: AppMotion.standard,
        child: child,
        builder: (context, value, child) => Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - value) * offsetY),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Chuyển đổi nội dung mượt mà bằng làm mờ kết hợp trượt nhẹ.
class SmoothSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const SmoothSwitcher({
    super.key,
    required this.child,
    this.duration = AppMotion.fast,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.standard,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Thanh tiến độ dạng viên thuốc nội suy mượt mà, cô lập vẽ lại bằng RepaintBoundary.
class AnimatedProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? valueColor;
  final Color? trackColor;

  const AnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.valueColor,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: clamped),
        duration: AppMotion.slow,
        curve: AppMotion.standard,
        builder: (context, animatedValue, _) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: LinearProgressIndicator(
            value: animatedValue,
            minHeight: height,
            backgroundColor: trackColor ?? AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(
              valueColor ?? AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Vòng tròn tiến độ hiện đại vẽ bằng CustomPainter nhẹ (không tốn layout), cô lập RepaintBoundary.
class AnimatedRingGauge extends StatelessWidget {
  final double value;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Widget? center;

  const AnimatedRingGauge({
    super.key,
    required this.value,
    this.size = 56,
    this.strokeWidth = 6,
    this.color = AppColors.primary,
    this.trackColor = AppColors.surfaceMuted,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: clamped),
          duration: AppMotion.slow,
          curve: AppMotion.standard,
          builder: (context, animatedValue, child) => CustomPaint(
            painter: _RingGaugePainter(
              progress: animatedValue,
              strokeWidth: strokeWidth,
              color: color,
              trackColor: trackColor,
            ),
            child: child,
          ),
          child: center != null ? Center(child: center) : null,
        ),
      ),
    );
  }
}

class _RingGaugePainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  const _RingGaugePainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final valuePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        valuePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingGaugePainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

/// Thẻ Hero hiện đại với nền gradient dịu và họa tiết tròn mờ nhẹ (vẽ bằng CustomPainter siêu nhẹ).
class AppHeroBanner extends StatelessWidget {
  final Gradient gradient;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const AppHeroBanner({
    super.key,
    required this.gradient,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadii.xl,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: gradient),
          child: CustomPaint(
            painter: const _HeroOrbPainter(),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class _HeroOrbPainter extends CustomPainter {
  const _HeroOrbPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final orbPaint = Paint()..color = Colors.white.withValues(alpha: 0.09);
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.12),
      size.height * 0.62,
      orbPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 1.05),
      size.height * 0.45,
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mục tab cho [AppPillTabBar].
class AppPillTabItem {
  final String label;
  final IconData icon;
  final Color accentColor;
  final Color softColor;

  const AppPillTabItem({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.softColor,
  });
}

/// Thanh chuyển tab dạng viên thuốc hiện đại, cuộn ngang linh hoạt, tối ưu độ mượt.
class AppPillTabBar extends StatelessWidget {
  final List<AppPillTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppPillTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              _PillTabButton(
                item: items[i],
                selected: i == selectedIndex,
                onTap: () => onSelected(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PillTabButton extends StatelessWidget {
  final AppPillTabItem item;
  final bool selected;
  final VoidCallback onTap;

  const _PillTabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected
                  ? item.accentColor.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.icon,
                size: 16,
                color: selected ? item.accentColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                item.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? item.accentColor : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thẻ nội dung hiện đại tối ưu GPU (bỏ shadow nặng trên danh sách cuộn, dùng viền tinh tế + nền sáng rõ).
class AppSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double radius;

  const AppSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color,
    this.borderColor,
    this.onTap,
    this.radius = AppRadii.lg,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppColors.surface;
    final border = borderColor ?? AppColors.border;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Huy hiệu icon mềm dùng đầu thẻ, danh mục hoặc mục danh sách.
class AppIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;
  final double radius;

  const AppIconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.background = AppColors.primarySoft,
    this.size = 40,
    this.iconSize = 20,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

/// Tiêu đề khu vực trực quan gồm icon nhỏ, tên mục và phần phụ tùy chọn.
class AppSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color color;
  final Color background;
  final Widget? trailing;

  const AppSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.color = AppColors.primary,
    this.background = AppColors.primarySoft,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppIconBadge(
          icon: icon,
          color: color,
          background: background,
          size: 34,
          iconSize: 18,
          radius: 10,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(subtitle!, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

enum AppBannerTone { info, success, warning, danger, neutral }

/// Thanh thông báo trạng thái dịu mắt dùng chung cho cảnh báo, giải thích, lỗi và phản hồi.
class AppNoticeBanner extends StatelessWidget {
  final String message;
  final AppBannerTone tone;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onDismiss;
  final String? dismissTooltip;
  final bool liveRegion;

  const AppNoticeBanner({
    super.key,
    required this.message,
    this.tone = AppBannerTone.info,
    this.icon,
    this.trailing,
    this.onDismiss,
    this.dismissTooltip,
    this.liveRegion = false,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, borderColor, defaultIcon) = switch (tone) {
      AppBannerTone.info => (
        AppColors.infoSoft,
        AppColors.info,
        AppColors.info.withValues(alpha: 0.22),
        Icons.info_outline_rounded,
      ),
      AppBannerTone.success => (
        AppColors.successSoft,
        AppColors.success,
        AppColors.success.withValues(alpha: 0.24),
        Icons.check_circle_outline_rounded,
      ),
      AppBannerTone.warning => (
        AppColors.warningSoft,
        AppColors.warning,
        AppColors.warning.withValues(alpha: 0.26),
        Icons.warning_amber_rounded,
      ),
      AppBannerTone.danger => (
        AppColors.dangerSoft,
        AppColors.danger,
        AppColors.danger.withValues(alpha: 0.25),
        Icons.error_outline_rounded,
      ),
      AppBannerTone.neutral => (
        AppColors.surfaceSoft,
        AppColors.textSecondary,
        AppColors.border,
        Icons.info_outline_rounded,
      ),
    };

    final banner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon ?? defaultIcon, size: 19, color: fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: tone == AppBannerTone.neutral
                    ? AppColors.textPrimary
                    : fg,
                height: 1.4,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
          if (onDismiss != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: dismissTooltip ?? 'Đóng thông báo',
              onPressed: onDismiss,
              icon: Icon(Icons.close_rounded, size: 18, color: fg),
            ),
        ],
      ),
    );

    if (liveRegion) {
      return Semantics(liveRegion: true, child: banner);
    }
    return banner;
  }
}

/// Nhãn trạng thái dạng viên thuốc gọn gàng, dễ đọc.
class AppStatusPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final Color background;

  const AppStatusPill({
    super.key,
    required this.label,
    this.icon,
    this.color = AppColors.primaryDark,
    this.background = AppColors.primarySoft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Trạng thái trống tinh tế có icon tròn mềm và nút gợi ý tùy chọn.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Color color;
  final Color background;
  final Widget? actions;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.color = AppColors.primary,
    this.background = AppColors.primarySoft,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppSurfaceCard(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description!,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          if (actions != null) ...[
            const SizedBox(height: 16),
            actions!,
          ],
        ],
      ),
    );
  }
}
