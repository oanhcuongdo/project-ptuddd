import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../scoring/pronunciation_scorer.dart';
import '../scoring/rate.dart';
import '../scoring/weak_sounds.dart';

class User {
  final int id;
  final String name;
  final int avatarColor;
  final int dailyGoalMinutes;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final String? firebaseUid;

  const User(
    this.id,
    this.name,
    this.avatarColor,
    this.dailyGoalMinutes,
    this.reminderEnabled,
    this.reminderHour,
    this.reminderMinute, {
    this.firebaseUid,
  });

  factory User.fromRow(Map<String, Object?> r) => User(
    r['id'] as int,
    r['name'] as String,
    (r['avatar_color'] as int?) ?? 0xFF6750A4,
    r['daily_goal_minutes'] as int,
    r['reminder_enabled'] == 1,
    r['reminder_hour'] as int,
    r['reminder_minute'] as int,
    firebaseUid: r['firebase_uid'] as String?,
  );
}

class DayStat {
  final String date;
  final int seconds;
  const DayStat(this.date, this.seconds);
}

class DailyScore {
  final String date;
  final double averageScore;
  final int attemptCount;
  const DailyScore(this.date, this.averageScore, this.attemptCount);
}

class PhonemeErrorStat {
  final String phoneme;
  final int count;
  const PhonemeErrorStat(this.phoneme, this.count);
}

class StreakStat {
  final int current;
  final int best;
  const StreakStat(this.current, this.best);
}

/// Điểm trung bình của một ngày; [avg] null nếu hôm đó không luyện.
class DayScore {
  final String date;
  final double? avg;
  final double? rate;
  const DayScore(this.date, this.avg, {this.rate});
}

/// Số ngày hiển thị trên biểu đồ xu hướng điểm.
const trendDays = 14;

class LessonStat {
  final int attempts;
  final double avgScore;
  final int bestScore;
  final Map<String, int> itemBest; // câu mẫu -> điểm cao nhất của từng mục
  const LessonStat(this.attempts, this.avgScore, this.bestScore, this.itemBest);
}

class Stats {
  final int streak;
  final int bestStreak;
  final int secondsToday;
  final int totalSeconds;
  final int attempts;
  final double avgScore;
  final List<DayStat> last7Days;
  final List<WeakSound>
  weakSounds; // âm hay sai nhất (theo tỉ lệ) trong các lượt gần đây
  final List<Map<String, Object?>> recentAttempts;
  final Map<String, LessonStat> lessons; // lesson id -> tiến độ từng bài
  final Rate? rate; // null until enough attempts
  final bool practicedToday; // hôm nay đã có ít nhất một lượt nói
  final List<DayScore> scoreTrend; // [trendDays] ngày gần nhất, cũ → mới

  const Stats(
    this.streak,
    this.bestStreak,
    this.secondsToday,
    this.totalSeconds,
    this.attempts,
    this.avgScore,
    this.last7Days,
    this.weakSounds,
    this.recentAttempts,
    this.lessons,
    this.rate,
    this.practicedToday,
    this.scoreTrend,
  );
}

/// Nhãn thứ trong tuần theo kiểu Việt Nam: T2…T7, CN.
String weekdayLabel(String date) => const [
  'T2',
  'T3',
  'T4',
  'T5',
  'T6',
  'T7',
  'CN',
][DateTime.parse(date).weekday - 1];

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Current streak counts back from today, or from yesterday if the user has
/// not practiced yet today (the streak is still alive until midnight).
({int current, int best}) computeStreak(Set<String> days, DateTime today) {
  var d = DateTime(today.year, today.month, today.day);
  // Lùi theo lịch (không trừ 24h) để không lệch ngày khi đổi giờ DST.
  if (!days.contains(dayKey(d))) d = DateTime(d.year, d.month, d.day - 1);
  var current = 0;
  while (days.contains(dayKey(d))) {
    current++;
    d = DateTime(d.year, d.month, d.day - 1);
  }

  var best = 0, run = 0;
  DateTime? prev;
  for (final k in days.toList()..sort()) {
    final day = DateTime.parse(k);
    run = prev != null && DateTime(prev.year, prev.month, prev.day + 1) == day
        ? run + 1
        : 1;
    if (run > best) best = run;
    prev = day;
  }
  return (current: current, best: best);
}

/// Số lượt nói gần nhất dùng để tính âm hay sai.
const weakWindow = 50;

class AppDatabase {
  final Database db;
  AppDatabase._(this.db);

  Future<void> close() => db.close();

  /// [path] chỉ dùng cho kiểm thử (vd. `inMemoryDatabasePath`).
  static Future<AppDatabase> open({String? path, int schemaVersion = 4}) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWebNoWebWorker; // web demo only
    }
    final db = await openDatabase(
      path ??
          (kIsWeb
              ? 'english_app.db'
              : join(await getDatabasesPath(), 'english_app.db')),
      version: schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            firebase_uid TEXT UNIQUE,
            avatar_color INTEGER NOT NULL DEFAULT 4284960932,
            daily_goal_minutes INTEGER NOT NULL DEFAULT 10,
            reminder_enabled INTEGER NOT NULL DEFAULT 1,
            reminder_hour INTEGER NOT NULL DEFAULT 20,
            reminder_minute INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL)''');
        await db.execute('''
          CREATE TABLE practice_sessions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            lesson_id TEXT NOT NULL,
            day TEXT NOT NULL,
            started_at TEXT NOT NULL,
            duration_seconds INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''
          CREATE TABLE attempts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            session_id INTEGER NOT NULL REFERENCES practice_sessions(id) ON DELETE CASCADE,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            expected_text TEXT NOT NULL,
            recognized_text TEXT NOT NULL,
            score INTEGER NOT NULL,
            confidence REAL NOT NULL,
            scoring_source TEXT NOT NULL DEFAULT 'offline',
            audio_path TEXT,
            result_json TEXT,
            created_at TEXT NOT NULL)''');
        await db.execute('''
          CREATE TABLE phoneme_errors(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            attempt_id INTEGER NOT NULL REFERENCES attempts(id) ON DELETE CASCADE,
            word TEXT NOT NULL,
            expected_phoneme TEXT,
            actual_phoneme TEXT,
            error_type TEXT NOT NULL)''');
        await db.execute(
          'CREATE INDEX idx_sessions_user_day ON practice_sessions(user_id, day)',
        );
        await db.execute('CREATE INDEX idx_attempts_user ON attempts(user_id)');
        await db.execute(
          'CREATE INDEX idx_attempts_user_created ON attempts(user_id, created_at)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE attempts ADD COLUMN scoring_source TEXT NOT NULL DEFAULT 'offline'",
          );
          await db.execute('ALTER TABLE attempts ADD COLUMN audio_path TEXT');
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_attempts_user_created ON attempts(user_id, created_at)',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE users ADD COLUMN avatar_color INTEGER NOT NULL DEFAULT 4284960932',
          );
        }
        if (oldVersion < 4 && newVersion >= 4) {
          await db.execute('ALTER TABLE attempts ADD COLUMN result_json TEXT');
          await db.execute('ALTER TABLE users ADD COLUMN firebase_uid TEXT');
          await db.execute(
            'CREATE UNIQUE INDEX idx_users_uid ON users(firebase_uid)',
          );
        }
      },
    );
    return AppDatabase._(db);
  }

  Future<List<User>> users() async =>
      (await db.query('users', orderBy: 'name')).map(User.fromRow).toList();

  Future<User> userForFirebase(String uid, String displayName) =>
      db.transaction((txn) async {
        final existing = await txn.query(
          'users',
          where: 'firebase_uid = ?',
          whereArgs: [uid],
        );
        if (existing.isNotEmpty) return User.fromRow(existing.single);
        // A matching name alone cannot establish ownership of old local data.
        final base = displayName.trim().isEmpty
            ? 'Học viên'
            : displayName.trim();
        var name = base;
        var suffix = 1;
        while ((await txn.query(
          'users',
          where: 'name = ?',
          whereArgs: [name],
        )).isNotEmpty) {
          name = '$base (${++suffix})';
        }
        final id = await txn.insert('users', {
          'name': name,
          'firebase_uid': uid,
          'created_at': DateTime.now().toIso8601String(),
        });
        return User.fromRow(
          (await txn.query('users', where: 'id = ?', whereArgs: [id])).single,
        );
      });

  Future<User> createUser(String name, {int avatarColor = 0xFF6750A4}) async {
    final id = await db.insert('users', {
      'name': name,
      'avatar_color': avatarColor,
      'created_at': DateTime.now().toIso8601String(),
    });
    return User.fromRow(
      (await db.query('users', where: 'id = ?', whereArgs: [id])).single,
    );
  }

  Future<User> updateProfile(
    User user, {
    String? name,
    int? avatarColor,
  }) async {
    await db.update(
      'users',
      {if (name != null) 'name': name.trim(), 'avatar_color': ?avatarColor},
      where: 'id = ?',
      whereArgs: [user.id],
    );
    return User.fromRow(
      (await db.query('users', where: 'id = ?', whereArgs: [user.id])).single,
    );
  }

  Future<void> deleteUser(int id) =>
      db.delete('users', where: 'id = ?', whereArgs: [id]);

  Future<User> updateSettings(
    User u, {
    int? goal,
    bool? reminder,
    int? hour,
    int? minute,
  }) async {
    await db.update(
      'users',
      {
        'daily_goal_minutes': goal ?? u.dailyGoalMinutes,
        'reminder_enabled': (reminder ?? u.reminderEnabled) ? 1 : 0,
        'reminder_hour': hour ?? u.reminderHour,
        'reminder_minute': minute ?? u.reminderMinute,
      },
      where: 'id = ?',
      whereArgs: [u.id],
    );
    return User.fromRow(
      (await db.query('users', where: 'id = ?', whereArgs: [u.id])).single,
    );
  }

  Future<int> startSession(int userId, String lessonId, {DateTime? at}) {
    final now = at ?? DateTime.now();
    return db.insert('practice_sessions', {
      'user_id': userId,
      'lesson_id': lessonId,
      'day': dayKey(now),
      'started_at': now.toIso8601String(),
    });
  }

  Future<void> endSession(int sessionId, int seconds) async {
    if (seconds <= 0) return;
    await db.update(
      'practice_sessions',
      {'duration_seconds': seconds},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> saveAttempt(
    int userId,
    int sessionId,
    PronunciationResult r, {
    DateTime? at,
    String? scoringSource,
    String? audioPath,
  }) => db.transaction((txn) async {
    scoringSource ??= r.source == ScoreSource.azure ? 'ai' : 'offline';
    if (scoringSource != 'ai' && scoringSource != 'offline') {
      throw ArgumentError.value(scoringSource, 'scoringSource');
    }
    final id = await txn.insert('attempts', {
      'session_id': sessionId,
      'user_id': userId,
      'expected_text': r.expectedText,
      'recognized_text': r.recognizedText,
      'score': r.score,
      'confidence': r.confidence,
      'scoring_source': scoringSource,
      'audio_path': audioPath,
      'result_json': jsonEncode(r.toJson()),
      'created_at': (at ?? DateTime.now()).toIso8601String(),
    });
    for (final e in r.errors) {
      await txn.insert('phoneme_errors', {
        'attempt_id': id,
        'word': e.word,
        'expected_phoneme': e.expected,
        'actual_phoneme': e.actual,
        'error_type': e.type.name,
      });
    }
  });

  Future<List<DailyScore>> dailyAverageScores(
    int userId, {
    int days = 7,
    DateTime? until,
  }) async {
    if (days <= 0) throw ArgumentError.value(days, 'days');
    final end = until ?? DateTime.now();
    final start = DateTime(end.year, end.month, end.day - days + 1);
    final rows = await db.rawQuery(
      'SELECT substr(created_at,1,10) AS day, AVG(score) AS av, COUNT(*) AS c FROM attempts WHERE user_id=? AND substr(created_at,1,10) BETWEEN ? AND ? GROUP BY day ORDER BY day',
      [userId, dayKey(start), dayKey(end)],
    );
    return [
      for (final r in rows)
        DailyScore(
          r['day'] as String,
          (r['av'] as num).toDouble(),
          r['c'] as int,
        ),
    ];
  }

  Future<List<DayStat>> dailyStudyDurations(
    int userId, {
    int days = 7,
    DateTime? until,
  }) async {
    final end = until ?? DateTime.now();
    final start = DateTime(end.year, end.month, end.day - days + 1);
    final rows = await db.rawQuery(
      'SELECT day, SUM(duration_seconds) AS secs FROM practice_sessions WHERE user_id=? AND day BETWEEN ? AND ? GROUP BY day ORDER BY day',
      [userId, dayKey(start), dayKey(end)],
    );
    return [
      for (final r in rows)
        DayStat(r['day'] as String, (r['secs'] as num).toInt()),
    ];
  }

  Future<StreakStat> streakForUser(int userId, {DateTime? today}) async {
    final rows = await db.rawQuery(
      'SELECT DISTINCT substr(created_at,1,10) AS day FROM attempts WHERE user_id=?',
      [userId],
    );
    final value = computeStreak(
      rows.map((r) => r['day'] as String).toSet(),
      today ?? DateTime.now(),
    );
    return StreakStat(value.current, value.best);
  }

  Future<List<PhonemeErrorStat>> topMispronouncedPhonemes(
    int userId, {
    int limit = 5,
  }) async {
    if (limit <= 0) throw ArgumentError.value(limit, 'limit');
    final rows = await db.rawQuery(
      "SELECT e.expected_phoneme AS p, COUNT(*) AS c FROM phoneme_errors e JOIN attempts a ON a.id=e.attempt_id WHERE a.user_id=? AND e.expected_phoneme IS NOT NULL AND e.expected_phoneme != '' GROUP BY e.expected_phoneme ORDER BY c DESC, p LIMIT ?",
      [userId, limit],
    );
    return [
      for (final r in rows) PhonemeErrorStat(r['p'] as String, r['c'] as int),
    ];
  }

  /// Fills an empty database with one demo learner: a 6-day streak ending
  /// yesterday (practicing today makes it 7), an older 8-day best streak, and
  /// attempts scored by the real scorer so errors and tips are consistent.
  Future<void> seedDemoIfEmpty() async {
    if ((await users()).isNotEmpty) return;
    final user = await createUser('Minh (demo)');
    const pairs = [
      ('th', 'I think three is enough', 'I sink tree is enough'),
      ('th', 'think', 'sink'),
      ('th', 'three', 'tree'),
      ('th', 'Thank you for this', 'Thank you for this'),
      ('vw', 'very', 'berry'),
      ('vw', 'We visit very warm villages', 'We visit very warm villages'),
      ('rl', 'right', 'light'),
      ('rl', 'The red light is right there', 'The red light is right there'),
      ('ii', 'sheep', 'ship'),
      ('ii', 'Please sit in this seat', 'Please sit in this seat'),
      ('final', 'cats', 'cat'),
      ('final', 'She likes cats and dogs', 'She like cat and dog'),
      ('ssh', 'She sells sea shells', 'see sells sea shells'),
      ('daily', 'Nice to meet you', 'Nice to meet you'),
    ];
    final today = DateTime.now();
    // Days ago with practice: 1..6 is the current streak, 10..17 the best one.
    final days = [
      for (var i = 1; i <= 6; i++) i,
      for (var i = 10; i <= 17; i++) i,
    ];
    var k = 0;
    for (final ago in days) {
      final start = DateTime(today.year, today.month, today.day - ago, 20, 5);
      final p = pairs[k % pairs.length];
      final sid = await db.insert('practice_sessions', {
        'user_id': user.id,
        'lesson_id': p.$1,
        'day': dayKey(start),
        'started_at': start.toIso8601String(),
        'duration_seconds': 360 + (ago * 97) % 420, // 6–13 min
      });
      for (var j = 0; j < 3; j++, k++) {
        final q = pairs[k % pairs.length];
        await saveAttempt(
          user.id,
          sid,
          scorePronunciation(q.$2, q.$3, confidence: 0.85),
          at: start.add(Duration(minutes: j * 2)),
        );
      }
    }
  }

  /// Toàn bộ lượt nói của người học, cũ nhất trước (dùng để xuất CSV).
  Future<List<Map<String, Object?>>> allAttempts(int userId) => db.query(
    'attempts',
    where: 'user_id = ?',
    whereArgs: [userId],
    orderBy: 'id',
  );

  Future<Stats> stats(int userId) async {
    final now = DateTime.now();
    // Một ngày chỉ tính vào streak nếu có ít nhất một lượt nói. Lấy ngày theo
    // thời điểm của lượt nói (không phải lúc bắt đầu phiên) để phiên kéo qua
    // nửa đêm không bị tính nhầm sang hôm trước.
    final dayRows = await db.rawQuery(
      '''
      SELECT DISTINCT substr(created_at, 1, 10) AS day FROM attempts
      WHERE user_id = ?''',
      [userId],
    );
    final streak = computeStreak(
      dayRows.map((r) => r['day'] as String).toSet(),
      now,
    );

    DateTime daysAgo(int n) => DateTime(now.year, now.month, now.day - n);
    final from = dayKey(daysAgo(6));
    final perDay = {
      for (final r in await db.rawQuery(
        '''
        SELECT day, SUM(duration_seconds) AS secs FROM practice_sessions
        WHERE user_id = ? AND day >= ? GROUP BY day''',
        [userId, from],
      ))
        r['day'] as String: (r['secs'] as int?) ?? 0,
    };
    final last7 = [
      for (var i = 6; i >= 0; i--)
        DayStat(dayKey(daysAgo(i)), perDay[dayKey(daysAgo(i))] ?? 0),
    ];

    final trendFrom = dayKey(daysAgo(trendDays - 1));
    // Carry the previous 20 scores into the chart, even on days without practice.
    final scores = await db.query(
      'attempts',
      columns: ['score', 'created_at'],
      where: 'user_id = ? AND created_at < ?',
      whereArgs: [userId, trendFrom],
      orderBy: 'created_at DESC, id DESC',
      limit: rateWindow,
    );
    final recentScores = [for (final row in scores) row['score'] as int];
    final trendRows = await db.query(
      'attempts',
      columns: ['score', 'created_at'],
      where: 'user_id = ? AND created_at >= ? AND created_at < ?',
      whereArgs: [userId, trendFrom, dayKey(daysAgo(-1))],
      orderBy: 'created_at, id',
    );
    final scoreTrend = <DayScore>[];
    var index = 0;
    for (var i = trendDays - 1; i >= 0; i--) {
      final day = dayKey(daysAgo(i));
      final startIndex = index;
      var totalForDay = 0;
      while (index < trendRows.length &&
          (trendRows[index]['created_at'] as String).startsWith(day)) {
        final score = trendRows[index++]['score'] as int;
        totalForDay += score;
        recentScores.insert(0, score);
        if (recentScores.length > rateWindow) recentScores.removeLast();
      }
      scoreTrend.add(
        DayScore(
          day,
          index == startIndex ? null : totalForDay / (index - startIndex),
          rate: computeRate(recentScores)?.value,
        ),
      );
    }

    final total =
        (await db.rawQuery(
              'SELECT SUM(duration_seconds) AS t FROM practice_sessions WHERE user_id = ?',
              [userId],
            )).single['t']
            as int?;
    final agg = (await db.rawQuery(
      'SELECT COUNT(*) AS c, AVG(score) AS avg FROM attempts WHERE user_id = ?',
      [userId],
    )).single;
    // Chỉ xét $weakWindow lượt nói gần nhất để phản ánh trình độ hiện tại.
    final windowTexts = await db.rawQuery(
      'SELECT expected_text AS t FROM attempts WHERE user_id = ? ORDER BY created_at DESC, id DESC LIMIT $weakWindow',
      [userId],
    );
    final windowErrors = await db.rawQuery(
      '''
      SELECT expected_phoneme AS p FROM phoneme_errors
      WHERE expected_phoneme IS NOT NULL AND attempt_id IN (
        SELECT id FROM attempts WHERE user_id = ? ORDER BY created_at DESC, id DESC LIMIT $weakWindow)''',
      [userId],
    );
    final recent = await db.query(
      'attempts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC, id DESC',
      limit: 10,
    );

    final perLesson = await db.rawQuery(
      '''
      SELECT s.lesson_id AS l, COUNT(*) AS c, AVG(a.score) AS avg, MAX(a.score) AS best
      FROM attempts a JOIN practice_sessions s ON s.id = a.session_id
      WHERE a.user_id = ? GROUP BY s.lesson_id''',
      [userId],
    );

    final perItem = await db.rawQuery(
      '''
      SELECT s.lesson_id AS l, a.expected_text AS t, MAX(a.score) AS best
      FROM attempts a JOIN practice_sessions s ON s.id = a.session_id
      WHERE a.user_id = ? GROUP BY s.lesson_id, a.expected_text''',
      [userId],
    );
    final itemBest = <String, Map<String, int>>{};
    for (final r in perItem) {
      (itemBest[r['l'] as String] ??= {})[r['t'] as String] = r['best'] as int;
    }

    return Stats(
      streak.current,
      streak.best,
      perDay[dayKey(now)] ?? 0,
      total ?? 0,
      agg['c'] as int,
      (agg['avg'] as num?)?.toDouble() ?? 0,
      last7,
      computeWeakSounds(
        [for (final r in windowTexts) r['t'] as String],
        [for (final r in windowErrors) r['p'] as String],
      ),
      recent,
      {
        for (final r in perLesson)
          r['l'] as String: LessonStat(
            r['c'] as int,
            (r['avg'] as num).toDouble(),
            r['best'] as int,
            itemBest[r['l'] as String] ?? const {},
          ),
      },
      computeRate(recentScores),
      dayRows.any((r) => r['day'] == dayKey(now)),
      scoreTrend,
    );
  }
}
