import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../../../core/theme/app_colors.dart';
import '../styles/chat_styles.dart';

const MethodChannel _mediaPermissionChannel =
    MethodChannel('vn.edu.ptuddd.buddytalk/media_permissions');

/// Mở link Meet bằng trình duyệt mặc định (Chrome trên Android / Safari trên iOS).
void openMeetInNewTab(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
}

/// Khung hiển thị phòng Video Call Jitsi Meet trên Android/iOS (WebView nhúng trực tiếp
/// có cấp quyền Camera & Microphone WebRTC) và tự fallback nhẹ nhàng trên môi trường Widget Test.
class JitsiMeetFrame extends StatefulWidget {
  final String meetUrl;
  final String roomTitle;

  const JitsiMeetFrame({
    super.key,
    required this.meetUrl,
    required this.roomTitle,
  });

  @override
  State<JitsiMeetFrame> createState() => _JitsiMeetFrameState();
}

class _JitsiMeetFrameState extends State<JitsiMeetFrame> {
  WebViewController? _controller;
  bool _isLoading = true;
  bool _hasError = false;

  bool get _supportsEmbeddedWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      WebViewPlatform.instance != null;

  @override
  void initState() {
    super.initState();
    if (_supportsEmbeddedWebView) {
      _initWebView();
    }
  }

  @override
  void didUpdateWidget(covariant JitsiMeetFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.meetUrl != widget.meetUrl && _controller != null) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
      _controller!.loadRequest(Uri.parse(widget.meetUrl));
    }
  }

  Future<void> _requestAndroidMediaPermissions() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _mediaPermissionChannel.invokeMethod<bool>('requestMediaPermissions');
    } catch (_) {
      // Bỏ qua nếu thiết bị không hỗ trợ channel hoặc người dùng từ chối
    }
  }

  Future<void> _initWebView() async {
    await _requestAndroidMediaPermissions();
    if (!mounted) return;

    const params = PlatformWebViewControllerCreationParams();
    final controller = WebViewController.fromPlatformCreationParams(
      params,
      onPermissionRequest: (WebViewPermissionRequest request) {
        request.grant();
      },
    );

    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setBackgroundColor(const Color(0xFF0F172A));
    // Dùng User-Agent trình duyệt chuẩn để Jitsi Meet mở thẳng phòng WebRTC
    // thay vì hiện banner yêu cầu tải ứng dụng Jitsi ngoài Play Store.
    await controller.setUserAgent(
      'Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    );
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) {
            setState(() {
              _isLoading = true;
              _hasError = false;
            });
          }
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _isLoading = false);
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() {
              _isLoading = false;
              _hasError = true;
            });
          }
        },
      ),
    );

    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setMediaPlaybackRequiresUserGesture(false);
    }

    await controller.loadRequest(Uri.parse(widget.meetUrl));

    if (!mounted) return;
    setState(() => _controller = controller);
  }

  @override
  Widget build(BuildContext context) {
    if (!_supportsEmbeddedWebView) {
      return _buildFallbackCard(context);
    }

    if (_hasError) {
      return _buildFallbackCard(
        context,
        subtitle:
            'Không thể tải trực tiếp khung Video Call. Bạn có thể thử tải lại hoặc mở bằng trình duyệt Chrome.',
        showRetry: true,
      );
    }

    return Container(
      color: const Color(0xFF0F172A),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_controller != null) WebViewWidget(controller: _controller!),
          if (_isLoading || _controller == null)
            Container(
              color: const Color(0xFF0F172A),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: ChatStyles.tealLight),
                  const SizedBox(height: 14),
                  Text(
                    'Đang kết nối Camera & Phòng Video Call...',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFallbackCard(
    BuildContext context, {
    String? subtitle,
    bool showRetry = false,
  }) {
    return Container(
      color: const Color(0xFF0F172A),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: ChatStyles.tealPrimary.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.videocam_rounded,
                  size: 32,
                  color: ChatStyles.tealLight,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.roomTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle ??
                    'Phòng Video Call Jitsi Meet đang hoạt động. Đồng hồ điểm danh lên chuỗi ở phía trên vẫn đang chạy trực tiếp.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.78),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  if (showRetry)
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _isLoading = true;
                          _hasError = false;
                        });
                        _controller?.loadRequest(Uri.parse(widget.meetUrl));
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: ChatStyles.tealPrimary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Thử tải lại'),
                    ),
                  FilledButton.icon(
                    onPressed: () => openMeetInNewTab(widget.meetUrl),
                    style: FilledButton.styleFrom(
                      backgroundColor: ChatStyles.tealPrimary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Mở bằng trình duyệt'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.meetUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã sao chép link phòng Meet!'),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.surfaceWhite,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Sao chép link Meet'),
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
