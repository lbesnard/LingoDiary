import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Web implementation of LocalDbService, on SharedPreferences (localStorage).
///
/// Lessons and home data are cached.  Everything the user enters goes through
/// an outbox that survives a reload, until the server has confirmed it.
class LocalDbService {
  // ---- Outbox ----

  static const _scores = 'scores';
  static const _diary = 'diary';
  static const _trials = 'trials';
  static const _lessonReviews = 'lesson_reviews';

  /// Per account, so that nothing is ever sent as another user.
  static Future<String> _outboxKey(String queue) async =>
      'web_outbox_${queue}_${await AuthService.getUsername() ?? ''}';

  static Future<List<Map<String, dynamic>>> _pending(String queue) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(await _outboxKey(queue));
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _store(
      String queue, List<Map<String, dynamic>> rows) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(await _outboxKey(queue), jsonEncode(rows));
  }

  // Changes to the outbox run one after the other: each reads the whole list.
  static Future<void> _lastChange = Future.value();

  static Future<T> _exclusive<T>(Future<T> Function() change) {
    final result = _lastChange.then((_) => change());
    _lastChange = result.then((_) {}, onError: (_) {});
    return result;
  }

  static Future<int> _enqueue(String queue, Map<String, dynamic> row) =>
      _exclusive(() async {
        final rows = await _pending(queue);
        final last = rows.isEmpty ? 0 : rows.last['id'] as int;
        // Based on the clock, so that ids are not reused within a session.
        final now = DateTime.now().millisecondsSinceEpoch;
        final id = now > last ? now : last + 1;
        rows.add({'id': id, ...row});
        await _store(queue, rows);
        return id;
      });

  static Future<void> _remove(
          String queue, bool Function(Map<String, dynamic> row) test) =>
      _exclusive(() async {
        final rows = await _pending(queue);
        rows.removeWhere(test);
        await _store(queue, rows);
      });

  // ---- Diary ----

  static Future<void> queueDiaryEntry(String date, List<String> sentences) =>
      _enqueue(_diary, {'date': date, 'sentences': sentences});

  static Future<void> markDiarySynced(int id) =>
      _remove(_diary, (row) => row['id'] == id);

  static Future<List<Map<String, dynamic>>> getUnsyncedDiaryEntries() async => [
        for (final row in await _pending(_diary))
          {...row, 'sentences': (row['sentences'] as List).cast<String>()}
      ];

  // ---- Lessons ----

  static const _lessonsKey = 'web_lessons_cache';
  static const _homeKey = 'web_home_cache';

  static Future<void> saveLessons(List<Map<String, dynamic>> lessons) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lessonsKey, jsonEncode(lessons));
  }

  static Future<List<Map<String, dynamic>>> getLessons() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lessonsKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  // ---- Home cache ----

  static Future<void> saveHomeData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_homeKey, jsonEncode(data));
  }

  static Future<Map<String, dynamic>?> getCachedHomeData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_homeKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // ---- SRS scores ----

  static Future<int> saveSrsScore({
    required String date,
    required int entryIndex,
    required int score,
  }) =>
      _enqueue(_scores, {
        'date': date,
        'entry_index': entryIndex,
        'score': score,
        'scored_at': DateTime.now().toUtc().toIso8601String(),
      });

  static Future<List<Map<String, dynamic>>> getUnsyncedScores() =>
      _pending(_scores);

  static Future<void> markScoreSynced(int id) =>
      _remove(_scores, (row) => row['id'] == id);

  static Future<void> cleanupOldSyncedRows({int days = 90}) async {}

  /// The browser keeps no history: the server's review log has it.
  static Future<Map<String, dynamic>> getReviewStats() =>
      ApiService.getReviewStats();

  /// Drops the caches.  Input that has not reached the server is kept.
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lessonsKey);
    await prefs.remove(_homeKey);
  }

  // ---- Lesson last_reviewed tracking ----

  static Future<void> saveLessonLastReviewed(
      String date, String timestamp) async {
    await _remove(_lessonReviews, (row) => row['date'] == date);
    await _enqueue(_lessonReviews, {'date': date, 'last_reviewed': timestamp});
  }

  static Future<List<Map<String, dynamic>>> getUnsyncedLessonReviews() =>
      _pending(_lessonReviews);

  static Future<void> markLessonReviewSynced(String date, String timestamp) =>
      _remove(
          _lessonReviews,
          (row) =>
              row['date'] == date && row['last_reviewed'] == timestamp);

  // ---- Day cache (not on web: always reads from the API) ----

  static Future<void> saveDayCache(
      String date, Map<String, dynamic> dayObject) async {}

  static Future<Map<String, dynamic>?> getDayCache(String date) async => null;

  // ---- Translation attempts ----

  static Future<void> savePendingTrials(
          String date, List<String> sentences, List<String> trials) =>
      _enqueue(_trials,
          {'date': date, 'sentences': sentences, 'trials': trials});

  static Future<List<Map<String, dynamic>>> getUnsyncedTrials() async => [
        for (final row in await _pending(_trials))
          {
            ...row,
            'sentences': (row['sentences'] as List).cast<String>(),
            'trials': (row['trials'] as List).cast<String>(),
          }
      ];

  static Future<void> markTrialSynced(int id) =>
      _remove(_trials, (row) => row['id'] == id);
}
