import 'dart:convert';

import '../../../core/text/text_utils.dart';

// TỪ ĐIỂN OFFLINE
// Nhận từ người học chạm trong lời bài hát, trả về nghĩa và "từ gốc" (lemma).
// Từ gốc dùng làm khóa của flashcard, nên "stars" và "star" là cùng một thẻ.

/// Một mục từ điển Anh – Việt.
class DictionaryEntry {
  const DictionaryEntry({
    required this.lemma,
    required this.ipa,
    required this.pos,
    required this.vi,
    this.example = '',
    this.exampleVi = '',
  });

  final String lemma; // từ gốc
  final String ipa; // phiên âm
  final String pos; // từ loại: noun, verb...
  final String vi; // nghĩa tiếng Việt
  final String example;
  final String exampleVi;

  factory DictionaryEntry.fromJson(String lemma, Map<String, dynamic> j) =>
      DictionaryEntry(
        lemma: lemma,
        ipa: j['ipa'] as String? ?? '',
        pos: j['pos'] as String? ?? '',
        vi: j['vi'] as String? ?? '',
        example: j['example'] as String? ?? '',
        exampleVi: j['exampleVi'] as String? ?? '',
      );
}

/// Kết quả tra một từ.
class LookupResult {
  const LookupResult({required this.surface, required this.lemma, this.entry});

  /// Từ đúng như trong lời bài hát (đã chuẩn hóa), ví dụ "stars".
  final String surface;

  /// Từ gốc, ví dụ "star".
  final String lemma;

  /// null nếu từ điển không có từ này.
  final DictionaryEntry? entry;

  bool get found => entry != null;
}

/// Đọc từ `assets/content/dictionary.json`, gồm hai bảng:
/// * `forms`: dạng biến thể → từ gốc (stars → star);
/// * `entries`: từ gốc → nghĩa, phiên âm, ví dụ.
class SongDictionary {
  SongDictionary._(this._forms, this._entries);

  factory SongDictionary.fromJsonString(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    return SongDictionary._(
      Map<String, String>.from(json['forms'] as Map),
      {
        for (final e in (json['entries'] as Map).entries)
          e.key as String: DictionaryEntry.fromJson(
            e.key as String,
            Map<String, dynamic>.from(e.value as Map),
          ),
      },
    );
  }

  final Map<String, String> _forms;
  final Map<String, DictionaryEntry> _entries;

  int get size => _entries.length;

  DictionaryEntry? entry(String lemma) => _entries[normalizeWord(lemma)];

  /// Tra [word], thử lần lượt từ cách chắc chắn nhất đến cách phỏng đoán.
  LookupResult lookup(String word) {
    final w = normalizeWord(word);

    // Cách 1: có trong bảng biến thể (stars → star).
    final lemma = _forms[w];
    if (lemma != null && _entries.containsKey(lemma)) {
      return LookupResult(surface: w, lemma: lemma, entry: _entries[lemma]);
    }

    // Cách 2: bản thân từ đó đã là từ gốc.
    if (_entries.containsKey(w)) {
      return LookupResult(surface: w, lemma: w, entry: _entries[w]);
    }

    // Cách 3: đoán từ gốc bằng cách bỏ đuôi -s, -ed, -ing...
    final guesses = guessLemmas(w);
    for (final guess in guesses) {
      final candidate = _forms[guess] ?? guess;
      final found = _entries[candidate];
      if (found != null) {
        return LookupResult(surface: w, lemma: candidate, entry: found);
      }
    }

    // Không tìm thấy nghĩa: trả về từ gốc đoán được, entry = null.
    return LookupResult(surface: w, lemma: guesses.isEmpty ? w : guesses.first);
  }

  /// Các từ gốc có thể có của [w], khả năng cao đứng trước.
  static List<String> guessLemmas(String w) {
    final out = <String>[];

    void add(String s) {
      if (s.length >= 2 && s != w && !out.contains(s)) out.add(s);
    }

    String cut(int count) => w.substring(0, w.length - count);

    // Dùng cho đuôi -ed và -ing: walked → walk, loved → love, stopped → stop.
    void addVerbStem(String stem) {
      add(stem);
      add('${stem}e');
      final doubled =
          stem.length > 2 && stem[stem.length - 1] == stem[stem.length - 2];
      if (doubled) add(stem.substring(0, stem.length - 1));
    }

    if (w.endsWith("'s")) add(cut(2));
    if (w.endsWith('ies')) add('${cut(3)}y'); // skies → sky
    if (w.endsWith('es')) add(cut(2));
    if (w.endsWith('s') && !w.endsWith('ss')) add(cut(1));
    if (w.endsWith('ied')) add('${cut(3)}y'); // cried → cry
    if (w.endsWith('ed')) addVerbStem(cut(2));
    if (w.endsWith('ing')) addVerbStem(cut(3));
    if (w.endsWith('est')) add(cut(3));
    if (w.endsWith('er')) add(cut(2));
    if (w.endsWith('ly')) add(cut(2));
    return out;
  }
}
