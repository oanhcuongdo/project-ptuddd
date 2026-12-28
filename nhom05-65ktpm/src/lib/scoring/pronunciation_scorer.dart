import 'phonemes.dart';

enum ErrorType { substitution, deletion, insertion }

/// Where a score came from, shown to the learner since the two can differ.
enum ScoreSource { azure, offline }

class PhonemeError {
  final int wordIndex;
  final String word;
  final String? expected; // null for insertion
  final String? actual; // null for deletion
  final ErrorType type;
  final bool atWordEnd;

  const PhonemeError(
    this.wordIndex,
    this.word,
    this.expected,
    this.actual,
    this.type,
    this.atWordEnd,
  );

  String get describe => switch (type) {
    ErrorType.substitution =>
      actual == null
          ? '/${ipa(expected!)}/ chưa chuẩn'
          : '/${ipa(expected!)}/ → /${ipa(actual!)}/',
    ErrorType.deletion => 'thiếu /${ipa(expected!)}/',
    ErrorType.insertion => 'thừa /${ipa(actual!)}/',
  };
}

class WordResult {
  final String word;
  final List<String> phonemes;
  final List<bool> correct;
  final int score;
  final List<double?>? phonemeScores;

  const WordResult(
    this.word,
    this.phonemes,
    this.correct,
    this.score, {
    this.phonemeScores,
  });
}

class PronunciationResult {
  final String expectedText;
  final String recognizedText;
  final int score;
  final double confidence;
  final List<WordResult> words;
  final List<PhonemeError> errors;
  final ScoreSource source;
  final double? accuracy;
  final double? fluency;
  final double? completeness;

  const PronunciationResult(
    this.expectedText,
    this.recognizedText,
    this.score,
    this.confidence,
    this.words,
    this.errors, {
    this.source = ScoreSource.offline,
    this.accuracy,
    this.fluency,
    this.completeness,
  });

  Map<String, Object?> toJson() => {
    'expected': expectedText,
    'recognized': recognizedText,
    'score': score,
    'confidence': confidence,
    'source': source.name,
    'accuracy': accuracy,
    'fluency': fluency,
    'completeness': completeness,
    'words': [
      for (final w in words)
        {
          'word': w.word,
          'phonemes': w.phonemes,
          'correct': w.correct,
          'score': w.score,
          'phonemeScores': w.phonemeScores,
        },
    ],
    'errors': [
      for (final e in errors)
        {
          'index': e.wordIndex,
          'word': e.word,
          'expected': e.expected,
          'actual': e.actual,
          'type': e.type.name,
          'atEnd': e.atWordEnd,
        },
    ],
  };

  factory PronunciationResult.fromJson(Map<String, dynamic> data) =>
      PronunciationResult(
        data['expected'] as String,
        data['recognized'] as String,
        data['score'] as int,
        (data['confidence'] as num).toDouble(),
        [
          for (final w in (data['words'] as List).cast<Map>())
            WordResult(
              w['word'] as String,
              (w['phonemes'] as List).cast<String>(),
              (w['correct'] as List).cast<bool>(),
              w['score'] as int,
              phonemeScores: (w['phonemeScores'] as List?)
                  ?.map((v) => (v as num?)?.toDouble())
                  .toList(),
            ),
        ],
        [
          for (final e in (data['errors'] as List).cast<Map>())
            PhonemeError(
              e['index'] as int,
              e['word'] as String,
              e['expected'] as String?,
              e['actual'] as String?,
              ErrorType.values.byName(e['type'] as String),
              e['atEnd'] as bool,
            ),
        ],
        source: ScoreSource.values.byName(data['source'] as String),
        accuracy: (data['accuracy'] as num?)?.toDouble(),
        fluency: (data['fluency'] as num?)?.toDouble(),
        completeness: (data['completeness'] as num?)?.toDouble(),
      );
}

class _Ph {
  final String p;
  final int word;
  final bool last;
  const _Ph(this.p, this.word, this.last);
}

/// Scores pronunciation by aligning the phonemes of the target text with
/// the phonemes of what the speech recognizer heard (weighted
/// Needleman–Wunsch: similar phonemes cost 0.5, others 1).
PronunciationResult scorePronunciation(
  String expected,
  String recognized, {
  double confidence = 0,
}) {
  final expWords = tokenize(expected);
  final exp = <_Ph>[];
  for (var w = 0; w < expWords.length; w++) {
    final ps = phonemesOf(expWords[w]);
    for (var i = 0; i < ps.length; i++) {
      exp.add(_Ph(ps[i], w, i == ps.length - 1));
    }
  }
  final act = tokenize(recognized).expand(phonemesOf).toList();

  final n = exp.length, m = act.length;
  final d = List.generate(n + 1, (_) => List<double>.filled(m + 1, 0));
  for (var i = 1; i <= n; i++) {
    d[i][0] = i.toDouble();
  }
  for (var j = 1; j <= m; j++) {
    d[0][j] = j.toDouble();
  }
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      final sub = d[i - 1][j - 1] + substitutionCost(exp[i - 1].p, act[j - 1]);
      final del = d[i - 1][j] + 1;
      final ins = d[i][j - 1] + 1;
      d[i][j] = [sub, del, ins].reduce((a, b) => a < b ? a : b);
    }
  }

  // Backtrace, attributing each edit to an expected word.
  final correct = List<bool>.filled(n, false);
  final wordCost = List<double>.filled(expWords.length, 0);
  final errors = <PhonemeError>[];
  var i = n, j = m;
  while (i > 0 || j > 0) {
    if (i > 0 && j > 0) {
      final c = substitutionCost(exp[i - 1].p, act[j - 1]);
      if ((d[i][j] - (d[i - 1][j - 1] + c)).abs() < 1e-9) {
        final e = exp[i - 1];
        if (c == 0) {
          correct[i - 1] = true;
        } else {
          wordCost[e.word] += c;
          errors.add(
            PhonemeError(
              e.word,
              expWords[e.word],
              e.p,
              act[j - 1],
              ErrorType.substitution,
              e.last,
            ),
          );
        }
        i--;
        j--;
        continue;
      }
    }
    if (i > 0 && (j == 0 || (d[i][j] - (d[i - 1][j] + 1)).abs() < 1e-9)) {
      final e = exp[i - 1];
      wordCost[e.word] += 1;
      errors.add(
        PhonemeError(
          e.word,
          expWords[e.word],
          e.p,
          null,
          ErrorType.deletion,
          e.last,
        ),
      );
      i--;
    } else {
      // Extra sound: charge it to the word it follows (or the first word).
      final w = i > 0 ? exp[i - 1].word : 0;
      if (expWords.isNotEmpty) {
        wordCost[w] += 1;
        errors.add(
          PhonemeError(
            w,
            expWords[w],
            null,
            act[j - 1],
            ErrorType.insertion,
            false,
          ),
        );
      }
      j--;
    }
  }

  final words = <WordResult>[];
  var k = 0;
  for (var w = 0; w < expWords.length; w++) {
    final ps = phonemesOf(expWords[w]);
    final s = (100 * (1 - wordCost[w] / ps.length)).clamp(0, 100).round();
    words.add(
      WordResult(expWords[w], ps, correct.sublist(k, k + ps.length), s),
    );
    k += ps.length;
  }

  final total = n == 0 ? 0.0 : (1 - d[n][m] / n).clamp(0.0, 1.0) * 100;
  // Recognizer confidence nudges the score when the engine reports it.
  final blended = confidence > 0
      ? total * 0.9 + confidence.clamp(0, 1) * 10
      : total;
  return PronunciationResult(
    expected,
    recognized,
    m == 0 ? 0 : blended.round(),
    confidence,
    words,
    errors.reversed.toList(),
  );
}

final _timeArtifact = RegExp(
  r'\b\d+:\d+\b|\b[ap]\.?m\.?',
  caseSensitive: false,
);

/// Chọn phương án nhận dạng hợp lý nhất từ danh sách alternates của STT:
/// giữ nguyên phương án đầu tiên trừ khi nó bị chuẩn hóa thành định dạng giờ
/// (vd. "I think 3:00 p.m.") và trong alternates có phương án sạch hơn.
String pickBestTranscript(String expected, List<String> alternates) {
  if (alternates.isEmpty) return '';
  final first = alternates.first.trim();
  if (alternates.length == 1 || !_timeArtifact.hasMatch(first)) return first;
  final clean = [
    for (final a in alternates)
      if (a.trim().isNotEmpty && !_timeArtifact.hasMatch(a)) a.trim(),
  ];
  if (clean.isEmpty) return first;
  var best = clean.first;
  var bestScore = scorePronunciation(expected, best).score;
  for (final candidate in clean.skip(1)) {
    final s = scorePronunciation(expected, candidate).score;
    if (s > bestScore) {
      bestScore = s;
      best = candidate;
    }
  }
  return best;
}
