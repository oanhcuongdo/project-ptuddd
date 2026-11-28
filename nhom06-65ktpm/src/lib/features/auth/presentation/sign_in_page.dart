import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_widgets.dart';
import '../domain/auth_repository.dart';
import 'auth_feedback.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _form = GlobalKey<FormState>();
  final _emailField = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _feedback;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
        ? null
        : 'Nhập email hợp lệ.';
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      await action();
      if (mounted) setState(() => _feedback = success);
    } catch (error) {
      if (mounted) setState(() => _feedback = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submitEmail() {
    if (_busy || !_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final password = _password.text;
    _run(() async {
      if (_registering) {
        await widget.auth.registerWithEmail(email, password);
      } else {
        await widget.auth.signInWithEmail(email, password);
      }
      TextInput.finishAutofillContext();
    });
  }

  void _resetPassword() {
    if (_busy || !_emailField.currentState!.validate()) return;
    _run(
      () => widget.auth.sendPasswordReset(_email.text.trim()),
      success:
          'Nếu email có tài khoản, bạn sẽ nhận được hướng dẫn đặt lại mật khẩu.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            final isWide = constraints.maxWidth >= 740;
            final formCard = _buildAuthCard(theme);

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: AppBreakpoints.horizontalPadding(
                  constraints.maxWidth,
                ),
                vertical: isWide ? 16 : 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 940 : 440),
                  child: SmoothEntrance(
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(flex: 5, child: _buildBrandHero(theme)),
                              const SizedBox(width: 28),
                              Expanded(flex: 5, child: formCard),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildCompactBrandHeader(theme),
                              const SizedBox(height: 12),
                              formCard,
                            ],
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

  Widget _buildCompactBrandHeader(ThemeData theme) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.14),
            ),
          ),
          child: const Icon(
            Icons.spa_rounded,
            size: 30,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Trợ lý kỷ luật & lối sống lành mạnh',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildBrandHero(ThemeData theme) {
    const pillars = [
      (
        icon: Icons.check_circle_outline_rounded,
        title: 'Thói quen & Chuỗi kỷ luật',
        subtitle: 'Check-in hằng ngày, bỏ qua có lý do không mất streak.',
        color: AppColors.featureHabits,
        bg: AppColors.featureHabitsSoft,
      ),
      (
        icon: Icons.calendar_view_week_rounded,
        title: 'Lịch tuần linh hoạt',
        subtitle: 'Tự sắp xếp theo ca làm, giờ bận và nhu cầu cá nhân.',
        color: AppColors.featurePlanner,
        bg: AppColors.featurePlannerSoft,
      ),
      (
        icon: Icons.bedtime_outlined,
        title: 'Giấc ngủ, Vận động & Dinh dưỡng',
        subtitle: 'Ghi nhận minh bạch, tôn trọng quyền riêng tư của bạn.',
        color: AppColors.featureSleep,
        bg: AppColors.featureSleepSoft,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppStatusPill(
          label: 'Nhóm 06 • HealthyLife',
          icon: Icons.spa_rounded,
        ),
        const SizedBox(height: 16),
        Text(
          'Xây dựng nhịp sống lành mạnh theo cách của bạn',
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28),
        ),
        const SizedBox(height: 10),
        Text(
          'Theo dõi thói quen, lập lịch tuần, giấc ngủ, vận động và nhật ký bữa ăn trong một không gian gọn gàng, nhẹ nhàng.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        for (final item in pillars) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBadge(
                  icon: item.icon,
                  color: item.color,
                  background: item.bg,
                  size: 40,
                  iconSize: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(item.subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAuthCard(ThemeData theme) {
    final isResetNotice =
        _feedback != null && _feedback!.startsWith('Nếu email có tài khoản');

    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      radius: AppRadii.xl,
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SmoothSwitcher(
                duration: AppMotion.fast,
                child: Align(
                  key: ValueKey(_registering),
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _registering
                            ? 'Tạo tài khoản'
                            : 'Đăng nhập vào HealthyLife',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _registering
                            ? 'Bắt đầu hành trình duy trì thói quen mỗi ngày.'
                            : 'Chào mừng trở lại, tiếp tục kế hoạch hôm nay.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: _emailField,
                controller: _email,
                enabled: !_busy,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  isDense: true,
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                validator: _validateEmail,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _password,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: 'Mật khẩu',
                  isDense: true,
                  helperText: _registering ? 'Ít nhất 6 ký tự' : null,
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: _busy
                        ? null
                        : () => setState(() => _showPassword = !_showPassword),
                  ),
                ),
                obscureText: !_showPassword,
                enableSuggestions: false,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                autofillHints: [
                  _registering
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                onFieldSubmitted: (_) => _submitEmail(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Nhập mật khẩu.';
                  }
                  if (_registering && value.length < 6) {
                    return 'Mật khẩu cần ít nhất 6 ký tự.';
                  }
                  return null;
                },
              ),
              AnimatedSize(
                duration: AppMotion.fast,
                curve: AppMotion.standard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_feedback case final text?) ...[
                      const SizedBox(height: 10),
                      AppNoticeBanner(
                        message: text,
                        tone: isResetNotice
                            ? AppBannerTone.info
                            : AppBannerTone.danger,
                        liveRegion: true,
                      ),
                    ],
                    if (_busy) ...[
                      const SizedBox(height: 10),
                      const ClipRRect(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadii.pill),
                        ),
                        child: LinearProgressIndicator(
                          semanticsLabel: 'Đang xử lý',
                          minHeight: 5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _busy ? null : _submitEmail,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _registering
                          ? Icons.person_add_alt_1_rounded
                          : Icons.login_rounded,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _registering ? 'Đăng ký' : 'Đăng nhập',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'hoặc',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run(widget.auth.signInWithGoogle),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.g_mobiledata_rounded, size: 22),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Tiếp tục với Google',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                children: [
                  if (!_registering)
                    TextButton(
                      onPressed: _busy ? null : _resetPassword,
                      child: const Text('Quên mật khẩu?'),
                    ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            _form.currentState!.reset();
                            _password.clear();
                            setState(() {
                              _registering = !_registering;
                              _showPassword = false;
                              _feedback = null;
                            });
                          },
                    child: Text(
                      _registering ? 'Quay lại đăng nhập' : 'Tạo tài khoản mới',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
