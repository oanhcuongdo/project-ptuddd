import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../app_state.dart';
import '../data/active_timer.dart';
import '../data/lessons.dart';
import '../data/session_summary.dart';
import '../scoring/azure_scorer.dart';
import '../scoring/feedback.dart';
import '../scoring/phonemes.dart';
import '../scoring/pronunciation_scorer.dart';
import '../services/audio_recorder_service.dart';

class PracticeScreen extends StatefulWidget {
  final Lesson lesson;
  final int sessionId;
  final ActiveTimer watch;
  final Map<String, int>
  itemBest; // điểm cao nhất đã có của từng mục (câu mẫu → điểm)
  final int startIndex;

  const PracticeScreen({
    super.key,
    required this.lesson,
    required this.sessionId,
    required this.watch,
    this.itemBest = const {},
    this.startIndex = 0,
  });

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  final _recorder = AudioRecorderService();
  final _level = ValueNotifier<double>(0.0);
  StreamSubscription<double>? _amplitudeSub;
  bool _sttReady = false;
  String? _sttError;
  late int _index = widget.startIndex;
  late final Map<String, int> _best = {...widget.itemBest};
  final _summary = SessionSummary();
  String _heard = '';
  List<String> _alternates = const [];
  PronunciationResult? _result;
  bool get _hasAzure => azureKey.isNotEmpty && azureRegion.isNotEmpty;
  late bool _useAzure = _hasAzure;
  bool _isRecordingAzure = false;
  bool _isScoringAzure = false;

  String get _target => widget.lesson.items[_index];

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.4);
    _initStt();
  }

  Future<void> _initStt() async {
    final ok = await _stt.initialize(
      onError: (e) {
        if (!mounted) return;
        setState(
          () => _sttError = switch (e.errorMsg) {
            'error_speech_timeout' || 'error_no_match' =>
              'Không nghe rõ giọng nói. Hãy nói to, gần micro hơn rồi thử lại.',
            'error_network' || 'error_network_timeout' || 'error_server' =>
              'Lỗi mạng. Nhận dạng giọng nói cần kết nối Internet.',
            'error_audio' || 'error_permission' =>
              'Không truy cập được micro. Hãy kiểm tra quyền.',
            _ => 'Lỗi nhận dạng: ${e.errorMsg}. Hãy thử lại.',
          },
        );
      },
      onStatus: (_) {
        if (mounted) setState(() {});
      },
    );
    if (mounted) {
      setState(() {
        _sttReady = ok;
        if (!ok) _sttError = 'Thiết bị không hỗ trợ nhận dạng giọng nói hoặc chưa cấp quyền micro.';
      });
    }
  }

  @override
  void dispose() {
    unawaited(_amplitudeSub?.cancel());
    _level.dispose();
    unawaited(_recorder.dispose());
    _stt.cancel();
    _tts.stop();
    super.dispose();
  }

  Future<void> _startAzureRecording() async {
    widget.watch.touch();
    await _tts.stop();
    setState(() {
      _heard = '';
      _alternates = const [];
      _result = null;
      _sttError = null;
    });
    final perm = await _recorder.requestMicrophonePermission();
    if (!mounted) return;
    if (perm != MicrophonePermissionState.granted) {
      setState(() {
        _sttError = perm == MicrophonePermissionState.permanentlyDenied ||
                perm == MicrophonePermissionState.restricted
            ? 'Quyền micro đang bị chặn. Hãy mở Cài đặt để cấp quyền.'
            : 'Cần quyền microphone để thu âm gửi chấm AI Azure.';
      });
      return;
    }
    try {
      await _recorder.startRecording();
      await _amplitudeSub?.cancel();
      _level.value = 0.0;
      _amplitudeSub = _recorder.amplitudeStream().listen(
        (v) {
          if (mounted) _level.value = v;
        },
        onError: (_) {},
      );
      if (mounted) setState(() => _isRecordingAzure = true);
    } catch (e) {
      if (mounted) {
        setState(() => _sttError = 'Không thể khởi động thu âm WAV: $e');
      }
    }
  }

  Future<void> _stopAndScoreAzure() async {
    widget.watch.touch();
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    _level.value = 0.0;
    setState(() {
      _isRecordingAzure = false;
      _isScoringAzure = true;
    });
    String? path;
    try {
      path = await _recorder.stopRecording();
      if (path == null) {
        if (mounted) setState(() => _sttError = 'Không tạo được bản ghi WAV.');
        return;
      }
      final wav = await File(path).readAsBytes();
      final result = await assessWithAzure(
        wav,
        _target,
        key: azureKey,
        region: azureRegion,
      );
      if (!mounted) return;
      await _recordResult(result, audioPath: path);
    } catch (_) {
      await _recorder.deleteTempFile(path);
      if (!mounted) return;
      setState(() {
        _useAzure = false;
        _sttError =
            'Không kết nối được Azure AI — đã tự chuyển sang chế độ offline, hãy nhấn micro đọc lại.';
      });
    } finally {
      if (mounted) setState(() => _isScoringAzure = false);
    }
  }

  Future<void> _recordResult(
    PronunciationResult result, {
    String? audioPath,
  }) async {
    setState(() {
      _heard = result.recognizedText;
      _result = result;
    });
    if (result.recognizedText.trim().isEmpty &&
        result.source == ScoreSource.offline) {
      return;
    }
    setState(() {
      _summary.add(
        result.expectedText,
        result.score,
        widget.itemBest[result.expectedText] ?? 0,
      );
      if (result.score > (_best[result.expectedText] ?? 0)) {
        _best[result.expectedText] = result.score;
      }
    });
    final state = context.read<AppState>();
    await state.db.saveAttempt(
      state.user!.id,
      widget.sessionId,
      result,
      scoringSource: result.source == ScoreSource.azure ? 'ai' : 'offline',
      audioPath: audioPath,
    );
    // Persist time so far in case the app is killed mid-session.
    await state.db.endSession(widget.sessionId, widget.watch.elapsedSeconds());
  }

  Future<void> _listen() async {
    widget.watch.touch();
    await _tts.stop();
    await _stt.cancel();
    _level.value = 0.0;
    setState(() {
      _heard = '';
      _alternates = const [];
      _result = null;
      _sttError = null;
    });
    await _stt.listen(
      onResult: _onResult,
      onSoundLevelChange: (level) {
        if (mounted) _level.value = ((level + 2.0) / 12.0).clamp(0.0, 1.0);
      },
      listenOptions: SpeechListenOptions(
        localeId: 'en_US',
        listenMode: ListenMode.dictation,
        partialResults: true,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 4),
        cancelOnError: true,
        // Deliberately no contextualPhrases: biasing the recognizer toward
        // the target text would hide the learner's mistakes.
      ),
    );
  }

  Future<void> _onResult(SpeechRecognitionResult r) async {
    if (!mounted) return;
    final seen = <String>{};
    final alts = <String>[
      for (final a in r.alternates)
        if (a.recognizedWords.trim().isNotEmpty &&
            seen.add(a.recognizedWords.trim()))
          a.recognizedWords.trim(),
    ];
    final chosen = alts.isEmpty
        ? r.recognizedWords
        : pickBestTranscript(_target, alts);
    setState(() => _heard = chosen);
    if (!r.finalResult) return;
    _level.value = 0.0;
    double conf = r.hasConfidenceRating ? r.confidence : 0;
    for (final a in r.alternates) {
      if (a.recognizedWords.trim() == chosen && a.hasConfidenceRating) {
        conf = a.confidence;
        break;
      }
    }
    final others = [
      for (final a in alts)
        if (a != chosen) a,
    ].take(3).toList();
    setState(() => _alternates = others);
    final result = await scoreAttempt(_target, chosen, confidence: conf);
    if (!mounted) return;
    await _recordResult(result);
  }

  Future<void> _rescoreAlternate(String chosen) async {
    if (!mounted) return;
    final all = [_heard, ..._alternates];
    setState(() {
      _alternates = [
        for (final a in all)
          if (a.trim().isNotEmpty && a != chosen) a,
      ].take(3).toList();
    });
    final result = await scoreAttempt(_target, chosen);
    if (!mounted) return;
    await _recordResult(result);
  }

  void _go(int delta) {
    if (_isRecordingAzure || _isScoringAzure || _stt.isListening) return;
    setState(() {
      widget.watch.touch();
      _index = (_index + delta) % widget.lesson.items.length;
      _heard = '';
      _alternates = const [];
      _result = null;
      _sttError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listening = _useAzure ? _isRecordingAzure : _stt.isListening;
    final busyControls = listening || _isScoringAzure;
    return Scaffold(
      appBar: AppBar(title: Text(widget.lesson.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${_index + 1}/${widget.lesson.items.length}'
            '${_best[_target] == null ? '' : ' • cao nhất ${_best[_target]}'}'
            '${(_best[_target] ?? 0) >= masteryScore ? ' ✅ thành thạo' : ''}',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 12),
          Text(
            _target,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          Text(
            ipaOfText(_target),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () {
                widget.watch.touch();
                _tts.speak(_target);
              },
              icon: const Icon(Icons.volume_up),
              label: const Text('Nghe mẫu'),
            ),
          ),
          const SizedBox(height: 12),
          if (_hasAzure) ...[
            Center(
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('AI Azure (WAV)'),
                    selected: _useAzure,
                    onSelected: busyControls
                        ? null
                        : (_) => setState(() {
                              _useAzure = true;
                              _sttError = null;
                            }),
                  ),
                  ChoiceChip(
                    label: const Text('Offline'),
                    selected: !_useAzure,
                    onSelected: busyControls
                        ? null
                        : (_) => setState(() {
                              _useAzure = false;
                              _sttError = null;
                            }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Center(
            child: FloatingActionButton.large(
              heroTag: 'mic',
              tooltip: listening ? 'Dừng' : 'Nhấn và đọc to',
              backgroundColor: listening ? theme.colorScheme.error : null,
              onPressed: _isScoringAzure
                  ? null
                  : _useAzure
                      ? (listening ? _stopAndScoreAzure : _startAzureRecording)
                      : (!_sttReady
                            ? null
                            : (listening ? _stt.stop : _listen)),
              child: _isScoringAzure
                  ? const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : Icon(listening ? Icons.stop : Icons.mic),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isScoringAzure
                ? 'Đang chấm điểm bằng AI Azure…'
                : listening
                    ? (_useAzure
                          ? 'Đang ghi WAV 16 kHz… Nhấn để dừng và chấm AI'
                          : 'Đang nghe…')
                    : 'Nhấn micro và đọc to câu trên',
            textAlign: TextAlign.center,
          ),
          if (listening) ...[
            const SizedBox(height: 8),
            ValueListenableBuilder<double>(
              valueListenable: _level,
              builder: (_, v, _) => LinearProgressIndicator(value: v),
            ),
          ],
          if (_heard.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Nghe được: "$_heard"',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          if (_alternates.isNotEmpty && _result != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  Text(
                    'Phương án máy nghe khác (chạm để chấm lại):',
                    style: theme.textTheme.labelMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final alt in _alternates)
                        ActionChip(
                          label: Text(alt),
                          onPressed: () => _rescoreAlternate(alt),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          if (_sttError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _sttError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          if (_result != null) ...[
            const Divider(height: 32),
            FeedbackView(
              result: _result!,
              currentLessonId: widget.lesson.id,
              speak: _tts.speak,
            ),
          ],
          if (_summary.attempts > 0)
            Card(
              margin: const EdgeInsets.only(top: 16),
              child: ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(
                  'Phiên này: ${_summary.attempts} lượt • TB ${_summary.average.round()}',
                ),
                subtitle: _summary.newlyMastered.isEmpty
                    ? null
                    : Text(
                        'Mới thành thạo ${_summary.newlyMastered.length} mục: '
                        '${_summary.newlyMastered.join(', ')}',
                      ),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: () => _go(-1),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Trước'),
              ),
              FilledButton.icon(
                onPressed: () => _go(1),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Tiếp'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Score, per-phoneme highlighting, error list and improvement exercises.
class FeedbackView extends StatelessWidget {
  final PronunciationResult result;
  final String currentLessonId;
  final Future<dynamic> Function(String) speak;

  const FeedbackView({
    super.key,
    required this.result,
    required this.currentLessonId,
    required this.speak,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = result.score >= 75
        ? Colors.green
        : result.score >= 50
        ? Colors.orange
        : theme.colorScheme.error;
    final ok = theme.colorScheme.onSurface;
    final suggestions = suggestionsFor(result);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: result.score / 100,
                    strokeWidth: 7,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.2),
                  ),
                  Text('${result.score}', style: theme.textTheme.headlineSmall),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(verdict(result.score), style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      result.source == ScoreSource.azure
                          ? Icons.cloud_done_outlined
                          : Icons.offline_bolt_outlined,
                      size: 16,
                    ),
                    label: Text(
                      result.source == ScoreSource.azure
                          ? 'AI Azure'
                          : 'Offline (Needleman–Wunsch)',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Phân tích từng âm (đỏ = sai):',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final w in result.words)
              Column(
                children: [
                  Text(
                    w.word,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: w.score == 100 ? ok : theme.colorScheme.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: '/'),
                        for (var i = 0; i < w.phonemes.length; i++)
                          TextSpan(
                            text: ipa(w.phonemes[i]),
                            style: w.correct[i]
                                ? null
                                : TextStyle(
                                    color: theme.colorScheme.error,
                                    decoration: TextDecoration.underline,
                                    fontWeight: FontWeight.bold,
                                  ),
                          ),
                        const TextSpan(text: '/'),
                      ],
                    ),
                  ),
                  Text('${w.score}', style: theme.textTheme.labelSmall),
                ],
              ),
          ],
        ),
        if (result.errors.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final e in result.errors)
            Text(
              '• ${e.word}: ${e.describe}',
              style: theme.textTheme.bodyMedium,
            ),
        ],
        for (final s in suggestions)
          Card(
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('💡 ${s.title}', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(s.tip),
                  if (s.practiceWords.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Luyện cặp từ (nhấn để nghe):',
                      style: theme.textTheme.labelLarge,
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final p in s.practiceWords)
                          ActionChip(
                            label: Text(p),
                            onPressed: () => speak(p.replaceAll('–', ',')),
                          ),
                      ],
                    ),
                  ],
                  if (s.lessonId != currentLessonId)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context, s.lessonId),
                        child: Text(
                          'Luyện bài "${lessonById(s.lessonId).title}"',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
