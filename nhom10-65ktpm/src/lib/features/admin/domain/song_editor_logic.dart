import 'dart:math';

import '../../songs/domain/lrc_parser.dart';
import '../../songs/domain/song.dart';

// QUY TẮC CỦA MÀN BIÊN TẬP BÀI HÁT
// Chỉ tính toán và kiểm tra, không có giao diện, nên kiểm thử riêng được.
//   1. Tạo id bài hát        slugify, newSongId
//   2. Xử lý ô nhập          resizeTranslations, parseKeywords
//   3. Căn thời gian lời     formatLrc, retimeLine
//   4. Dữ liệu trong form    SongDraft
//   5. Kiểm tra trước khi lưu  validateDraft

// ====================================================== 1. TẠO ID BÀI HÁT

// Hai chuỗi cùng độ dài: chữ có dấu ở vị trí i đổi thành chữ không dấu ở i.
const _vnFrom = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
const _vnTo = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

/// Đổi tên bài thành dạng không dấu, nối bằng gạch ngang, tối đa 40 ký tự.
/// Không còn ký tự nào thì trả về `song`.
String slugify(String input) {
  final plain = StringBuffer();
  for (final ch in input.toLowerCase().split('')) {
    final i = _vnFrom.indexOf(ch);
    plain.write(i >= 0 ? _vnTo[i] : ch);
  }
  final slug = plain
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.isEmpty) return 'song';
  if (slug.length <= 40) return slug;
  return slug.substring(0, 40).replaceAll(RegExp(r'-+$'), '');
}

/// Id bài mới = tên không dấu + 4 ký tự ngẫu nhiên, không trùng [existingIds].
String newSongId(String title, Iterable<String> existingIds, {Random? random}) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final rnd = random ?? Random();
  final taken = existingIds.toSet();
  final base = slugify(title);
  while (true) {
    final suffix = List.generate(4, (_) => chars[rnd.nextInt(chars.length)]).join();
    final id = '$base-$suffix';
    if (!taken.contains(id)) return id;
  }
}

// ========================================================= 2. XỬ LÝ Ô NHẬP

/// Làm cho số bản dịch bằng số dòng lời: thiếu thì thêm ô trống, thừa thì cắt.
List<String> resizeTranslations(List<String> translations, int lineCount) => [
  for (var i = 0; i < lineCount; i++) i < translations.length ? translations[i] : '',
];

/// "family, love, Family" → [family, love]: tách dấu phẩy, bỏ trống, bỏ trùng.
List<String> parseKeywords(String input) {
  final seen = <String>{};
  return [
    for (final k in input.split(',').map((e) => e.trim()))
      if (k.isNotEmpty && seen.add(k.toLowerCase())) k,
  ];
}

// =================================================== 3. CĂN THỜI GIAN LỜI

/// Ghi [doc] trở lại thành văn bản LRC. Bỏ thẻ `offset` vì bộ đọc LRC đã áp
/// dụng độ lệch vào thời gian rồi; ghi lại thì sẽ bị lệch hai lần.
String formatLrc(LrcDocument doc) {
  final out = StringBuffer();
  for (final tag in doc.tags.entries) {
    if (tag.key == 'offset') continue;
    out.writeln('[${tag.key}:${tag.value}]');
  }
  for (final line in doc.lines) {
    out.writeln('${LrcParser.format(line.start)}${line.text}');
  }
  if (doc.end != null) out.writeln(LrcParser.format(doc.end!));
  return out.toString();
}

/// Đặt câu thứ [lineIndex] bắt đầu tại [at], trả về văn bản LRC mới.
/// Các câu khác bị đẩy đi nếu cần, để thứ tự các câu không đổi.
String retimeLine(String lrcText, int lineIndex, Duration at) {
  const gap = Duration(milliseconds: 10);
  final doc = LrcParser.parse(lrcText);
  if (lineIndex < 0 || lineIndex >= doc.lines.length) return lrcText;

  // Bước 1: đặt thời gian mới, làm tròn xuống bội số 10 ms vì LRC chỉ ghi tới mức đó.
  final starts = [for (final l in doc.lines) l.start];
  final rounded = Duration(milliseconds: (at.inMilliseconds ~/ 10) * 10);
  starts[lineIndex] = rounded < Duration.zero ? Duration.zero : rounded;

  // Bước 2: các câu phía sau phải bắt đầu muộn hơn câu liền trước.
  for (var i = lineIndex + 1; i < starts.length; i++) {
    final earliest = starts[i - 1] + gap;
    if (starts[i] < earliest) starts[i] = earliest;
  }

  // Bước 3: các câu phía trước phải bắt đầu sớm hơn câu liền sau.
  for (var i = lineIndex - 1; i >= 0; i--) {
    final latest = starts[i + 1] - gap;
    if (starts[i] > latest) starts[i] = latest < Duration.zero ? Duration.zero : latest;
  }

  // Bước 4: bỏ mốc kết thúc nếu nó không còn nằm sau câu cuối.
  final end = doc.end;
  final endStillValid = end != null && end > starts.last;

  return formatLrc(
    LrcDocument(
      lines: [for (var i = 0; i < doc.lines.length; i++) LrcLine(starts[i], doc.lines[i].text)],
      tags: doc.tags,
      end: endStillValid ? end : null,
    ),
  );
}

// ==================================================== 4. DỮ LIỆU TRONG FORM

/// Những gì admin đang nhập, chưa lưu.
class SongDraft {
  const SongDraft({
    required this.title,
    required this.artist,
    required this.level,
    required this.topics,
    required this.genre,
    required this.license,
    required this.keywords,
    required this.audio,
    required this.cover,
    required this.lrcText,
    required this.translations,
    this.hidden = false,
  });

  final String title;
  final String artist;
  final String level;
  final List<String> topics;
  final String genre;
  final String license;
  final List<String> keywords;

  /// Đường dẫn tệp trên máy, tệp có sẵn trong app, hoặc URL http(s).
  final String audio;
  final String cover;
  final String lrcText;
  final List<String> translations;
  final bool hidden;

  /// Bản sao với đường dẫn nhạc và ảnh bìa mới (sau khi tệp đã được chép).
  SongDraft withMedia({required String audio, required String cover}) => SongDraft(
    title: title,
    artist: artist,
    level: level,
    topics: topics,
    genre: genre,
    license: license,
    keywords: keywords,
    audio: audio,
    cover: cover,
    lrcText: lrcText,
    translations: translations,
    hidden: hidden,
  );

  /// Tạo bài hát từ form. Những trường form không có (màu, tệp lrc, bài có
  /// sẵn hay không, thời gian sửa) lấy từ bài gốc [base].
  Song toSong(String id, {Song? base, int durationMs = 0}) => Song(
    id: id,
    title: title.trim(),
    artist: artist.trim(),
    level: level,
    topics: topics,
    genre: genre,
    durationMs: durationMs,
    audio: audio.trim(),
    lrc: base?.lrc ?? '',
    lrcText: lrcText,
    cover: cover.trim().isEmpty ? null : cover.trim(),
    color: base?.color ?? '#00796b',
    license: license.trim(),
    keywords: keywords,
    translations: translations,
    hidden: hidden,
    bundled: base?.bundled ?? false,
    updatedAt: base?.updatedAt ?? 0,
  );
}

// ============================================== 5. KIỂM TRA TRƯỚC KHI LƯU

/// [errors] chặn việc lưu; [warnings] chỉ hỏi lại, admin vẫn lưu được.
class DraftValidation {
  const DraftValidation(this.errors, this.warnings);

  final List<String> errors;
  final List<String> warnings;

  bool get ok => errors.isEmpty;
}

// Ba hàm dưới trả về câu báo lỗi, hoặc null nếu hợp lệ. Chúng được dùng cho cả
// từng ô nhập trong form lẫn validateDraft.

String? requiredText(String? v, String label) =>
    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập $label' : null;

/// Kiểm tra đường dẫn nhạc/ảnh. Chỉ được để trống khi không [required].
String? mediaRefError(String? v, {required bool required, required String label}) {
  final value = v?.trim() ?? '';
  if (value.isEmpty) return required ? 'Vui lòng chọn $label' : null;
  if (value.startsWith('http://') || value.startsWith('https://')) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return 'Đường dẫn không hợp lệ';
    return null;
  }
  if (value.contains('://')) return 'Chỉ hỗ trợ đường dẫn http(s)';
  return null;
}

String? lrcError(String? v) {
  if (v == null || v.trim().isEmpty) return 'Vui lòng nhập lời LRC';
  if (LrcParser.parse(v).lines.isEmpty) {
    return 'Lời LRC chưa có dòng nào hợp lệ (dạng [mm:ss.xx] lời)';
  }
  return null;
}

/// Kiểm tra toàn bộ form.
DraftValidation validateDraft(SongDraft d) {
  // Dấu ? trước phần tử: hàm trả về null (không lỗi) thì không thêm vào list.
  final errors = <String>[
    ?requiredText(d.title, 'tên bài hát'),
    ?requiredText(d.artist, 'ca sĩ / tác giả'),
    ?requiredText(d.license, 'nguồn / giấy phép'),
    ?mediaRefError(d.audio, required: true, label: 'tệp nhạc'),
    ?mediaRefError(d.cover, required: false, label: 'ảnh bìa'),
    ?lrcError(d.lrcText),
  ];
  final warnings = <String>[];

  if (!cefrLevels.contains(d.level)) errors.add('Trình độ không hợp lệ');

  // Mỗi dòng lời phải có một ô dịch; ô dịch để trống thì chỉ cảnh báo.
  final lineCount = LrcParser.parse(d.lrcText).lines.length;
  if (lineCount > 0) {
    if (d.translations.length != lineCount) {
      errors.add('Số bản dịch (${d.translations.length}) khác số dòng lời ($lineCount)');
    } else {
      final empty = d.translations.where((t) => t.trim().isEmpty).length;
      if (empty > 0) warnings.add('Còn $empty/$lineCount câu chưa có bản dịch');
    }
  }
  return DraftValidation(errors, warnings);
}
