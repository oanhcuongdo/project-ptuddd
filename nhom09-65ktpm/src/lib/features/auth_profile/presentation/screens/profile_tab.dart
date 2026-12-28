import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/routes/auth_routes.dart';
import '../../../../core/components/app_button.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/theme_mode_controller.dart';
import '../components/profile_header.dart';
import '../providers/auth_provider.dart';

/// Tab Hồ sơ — lắp ghép từ ProfileHeader + AppButton
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeController = context.watch<ThemeModeController?>();
    final profile = auth.currentProfile;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileHeader(profile: profile),
              const SizedBox(height: AppSpacing.xl),
              if (themeController != null) ...[
                _buildThemeSelector(context, themeController),
                const SizedBox(height: AppSpacing.xl),
              ],
              if (profile == null)
                AppButton(
                  label: 'Đăng nhập / Đăng ký',
                  icon: Icons.login,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AuthRoutes.login),
                )
              else
                OutlinedButton.icon(
                  onPressed: auth.signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Đăng xuất'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSelector(
    BuildContext context,
    ThemeModeController controller,
  ) {
    const modes = [
      (ThemeMode.system, 'Hệ thống'),
      (ThemeMode.light, 'Sáng'),
      (ThemeMode.dark, 'Tối'),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Giao diện', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Chọn chế độ sáng, tối hoặc theo thiết bị.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final (mode, label) in modes)
                  ChoiceChip(
                    label: Text(label),
                    selected: controller.themeMode == mode,
                    onSelected: (_) => _setThemeMode(context, controller, mode),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setThemeMode(
    BuildContext context,
    ThemeModeController controller,
    ThemeMode mode,
  ) async {
    try {
      await controller.setThemeMode(mode);
    } on StateError catch (error) {
      if (!context.mounted) rethrow;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }
}
