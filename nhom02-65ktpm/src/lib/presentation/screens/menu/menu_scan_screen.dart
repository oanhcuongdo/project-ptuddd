import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../application/analyze_food_text.dart';
import '../../../application/analyze_menu_photo.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/result.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/strings/menu_strings.dart';
import '../../../core/strings/scan_strings.dart';
import '../../../data/ai/image_preparer.dart';
import '../../../domain/enums.dart';
import '../../widgets/ai_error_view.dart';
import '../../widgets/disclaimer_note.dart';
import '../../widgets/tip_card.dart';
import '../review/review_meal_screen.dart';

/// Xem trước từng món mà không ghi vào nhật ký khi đang cân nhắc.
class MenuScanScreen extends StatefulWidget {
  const MenuScanScreen({super.key, this.source = ImageSource.camera});

  final ImageSource source;

  static Future<void> open(BuildContext context) async {
    final source = await _chooseSource(context);
    if (source == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MenuScanScreen(source: source)),
    );
  }

  static Future<ImageSource?> _chooseSource(BuildContext context) =>
      showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(MenuStrings.title, style: Theme.of(context).textTheme.titleLarge),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text(MenuStrings.camera),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text(MenuStrings.gallery),
                  subtitle: const Text(MenuStrings.gallerySub),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                const SizedBox(height: 8),
                Text(MenuStrings.privacy, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );

  @override
  State<MenuScanScreen> createState() => _MenuScanScreenState();
}

class _MenuScanScreenState extends State<MenuScanScreen> {
  final _preparer = sl<ImagePreparer>();
  final _analyzeMenu = sl<AnalyzeMenuPhoto>();
  final _analyzeText = sl<AnalyzeFoodText>();

  Uint8List? _image;
  bool _analyzing = false;
  bool _preparing = false;
  AppFailure? _failure;
  MenuAnalysis? _analysis;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pickAndAnalyze(widget.source));
  }

  Future<void> _chooseAnother() async {
    final source = await MenuScanScreen._chooseSource(context);
    if (source != null && mounted) await _pickAndAnalyze(source);
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    if (!mounted) return;
    final Uint8List? bytes;
    try {
      bytes = await _preparer.pick(source);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _image = null;
        _analysis = null;
        _failure = const AppFailure(FailureType.notRecognized, MenuStrings.pickFailed);
      });
      return;
    }
    if (!mounted) return;
    if (bytes == null) {
      if (_image == null) Navigator.of(context).pop();
      return;
    }
    setState(() => _image = bytes);
    await _runAnalysis();
  }

  Future<void> _runAnalysis() async {
    final image = _image;
    if (image == null) return;
    setState(() {
      _analyzing = true;
      _failure = null;
      _analysis = null;
    });
    final result = await _analyzeMenu(image);
    if (!mounted) return;
    setState(() {
      _analyzing = false;
      switch (result) {
        case Ok(:final value):
          _analysis = value;
        case Err(:final failure):
          _failure = failure;
      }
    });
  }

  /// Cách gọi chỉ là đề xuất. Người dùng tự xác nhận cách gọi thực tế ở bước sau.
  Future<void> _preview(MenuSuggestion suggestion) async {
    if (_preparing) return;
    setState(() => _preparing = true);
    final result = await _analyzeText(suggestion.menuItemName);
    if (!mounted) return;
    setState(() => _preparing = false);
    final saved = await switch (result) {
      Ok(:final value) => ReviewMealScreen.open(
          context,
          items: [value.copyWith(name: suggestion.menuItemName)],
          inputMethod: InputMethod.menu,
          fromAi: true,
          planning: true,
        ),
      Err() => ReviewMealScreen.openManual(
          context,
          name: suggestion.menuItemName,
          inputMethod: InputMethod.menu,
          planning: true,
        ),
    };
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final analysis = _analysis;
    final day = analysis?.day;
    return Scaffold(
      appBar: AppBar(title: const Text(MenuStrings.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_image != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 160,
                child: Image.memory(_image!, fit: BoxFit.contain, width: double.infinity),
              ),
            ),
          const SizedBox(height: 16),
          if (_analyzing || _preparing) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 12),
            Text(_preparing ? MenuStrings.preparing : MenuStrings.analyzing,
                textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          ],
          if (_failure != null)
            AiErrorView(
              failure: _failure!,
              onManual: () => ReviewMealScreen.openManual(
                context,
                inputMethod: InputMethod.menu,
                planning: true,
                replace: true,
              ),
              onRetry: _failure!.type == FailureType.notRecognized
                  ? _chooseAnother
                  : _runAnalysis,
              retryLabel: _failure!.type == FailureType.notRecognized
                  ? MenuStrings.scanAnother
                  : AppStrings.retry,
            ),
          if (analysis != null && !_preparing) ...[
            Text(
              MenuStrings.resultHeader(AppStrings.goal(analysis.goal)),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (day != null && day.mealCount > 0) ...[
              const SizedBox(height: 8),
              ListTile(
                tileColor: theme.colorScheme.secondaryContainer,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: const Icon(Icons.auto_stories_outlined),
                title: const Text(MenuStrings.today),
                subtitle: Text([day.summary, day.menuHint].where((s) => s.isNotEmpty).join('\n')),
              ),
            ],
            const SizedBox(height: 12),
            for (final s in analysis.suggestions) _SuggestionCard(suggestion: s, onPreview: _preview),
            const SizedBox(height: 8),
            const DisclaimerNote(full: true),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _chooseAnother,
              icon: const Icon(Icons.restaurant_menu),
              label: const Text(MenuStrings.scanAnother),
            ),
          ],
          const SizedBox(height: 12),
          Text(ScanStrings.privacyNote,
              textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.onPreview});

  final MenuSuggestion suggestion;
  final ValueChanged<MenuSuggestion> onPreview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suggestion.menuItemName,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (suggestion.howToOrder.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.record_voice_over_outlined, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                        text: '${MenuStrings.howToOrder}: ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: suggestion.howToOrder),
                    ])),
                  ),
                ],
              ),
            ],
            if (suggestion.reasons.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(MenuStrings.why, style: theme.textTheme.labelLarge),
              for (final tip in suggestion.reasons) TipCard(tip: tip),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: () => onPreview(suggestion),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text(MenuStrings.preview),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
