import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'generation_manager.dart';
import 'local_db_service.dart';
import 'sync_service.dart';

/// What a download is doing, or how the last one ended.
enum SyncPhase { idle, preparing, downloading, cachingText, done, cancelled, failed }

/// What became of a review score: on the server, waiting for a connection,
/// or refused because the sentence no longer exists.
enum ScoreStatus { sent, queued, rejected }

typedef ScoreOutcome = ({ScoreStatus status, int? intervalDays});

/// Global singleton that manages sync state across all screens.
/// Start a sync from any screen; progress is visible app-wide.
class SyncManager extends ChangeNotifier {
  SyncManager._();
  static final instance = SyncManager._();

  bool _cancelled = false;
  bool _cleanedUp = false;

  SyncPhase phase = SyncPhase.idle;
  int current = 0;
  int total = 0;
  String error = '';
  Timer? _dismissTimer;

  bool get isSyncing =>
      phase == SyncPhase.preparing ||
      phase == SyncPhase.downloading ||
      phase == SyncPhase.cachingText;

  /// 0.0–1.0, or null while the amount of work is unknown.
  double? get progress =>
      phase == SyncPhase.downloading && total > 0 ? current / total : null;

  /// Whether the server is currently reachable.
  bool isOnline = false;

  /// False until the first reachability check has finished.
  bool connectionChecked = false;
  Timer? _connectivityTimer;

  /// Starts a periodic server-reachability check (every 15 s).
  /// On Android: pings the configured server_url from SharedPreferences.
  /// On web: pings the same origin the page was served from (server is co-located).
  void startConnectivityWatch() {
    _connectivityTimer?.cancel();
    _checkConnectivity(); // immediate first check
    _connectivityTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkConnectivity(),
    );
  }

  Future<void> _checkConnectivity() async {
    try {
      final String base;
      if (kIsWeb) {
        // On web the Flutter app is served by the same Flask server, so we
        // ping our own origin — no SharedPreferences server_url needed.
        base = Uri.base.origin;
      } else {
        final prefs = await SharedPreferences.getInstance();
        final serverUrl = prefs.getString('server_url') ?? '';
        if (serverUrl.isEmpty) {
          _setOnline(false);
          return;
        }
        base = serverUrl.endsWith('/')
            ? serverUrl.substring(0, serverUrl.length - 1)
            : serverUrl;
      }
      await http
          .get(Uri.parse('$base/api/config'))  // any HTTP answer (even 401) means reachable
          .timeout(const Duration(seconds: 5));
      _setOnline(true);
    } catch (_) {
      _setOnline(false);
    }
  }

  void _setOnline(bool value) {
    final changed = isOnline != value || !connectionChecked;
    isOnline = value;
    connectionChecked = true;
    if (changed) notifyListeners();
    if (!value) return;
    flushPending();
    if (!_cleanedUp) {
      _cleanedUp = true;
      LocalDbService.cleanupOldSyncedRows();
    }
  }

  // ── Outbox ──────────────────────────────────────────────────────────────────

  /// True when sending the same thing again later can succeed: the server
  /// can't be reached, is failing, or wants a new login.
  static bool canRetry(Object e) {
    if (e is TimeoutException) return true;
    if (e is ApiException) {
      return e.statusCode >= 500 || e.statusCode == 401 || e.statusCode == 429;
    }
    // `http` wraps socket failures in a ClientException on some platforms.
    final text = e.toString();
    return text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('Connection refused') ||
        text.contains('Failed host lookup');
  }

  Future<void>? _flush;
  bool _flushAgain = false;

  /// Sends everything waiting in the outbox, oldest first.  A call while one is
  /// running makes it look again, and completes when nothing is left to try.
  Future<void> flushPending() {
    final running = _flush;
    if (running != null) {
      _flushAgain = true;
      return running;
    }
    return _flush = _runFlush();
  }

  Future<void> _runFlush() async {
    try {
      do {
        _flushAgain = false;
        await _sendLessonReviews();
        await _sendDiaryEntries();
        await _sendScores();
        await _sendTrials();
      } while (_flushAgain);
    } catch (e) {
      debugPrint('SyncManager: reading the outbox failed: $e');
    } finally {
      _flush = null;
    }
  }

  /// Sends [rows] one by one and takes each off the outbox once the server has
  /// answered for good.  Stops at the first failure worth retrying, so that
  /// the order is kept.  Returns whether any was accepted.
  Future<bool> _sendAll(
    List<Map<String, dynamic>> rows, {
    required Future<void> Function(Map<String, dynamic> row) send,
    required Future<void> Function(Map<String, dynamic> row) remove,
    void Function(Map<String, dynamic> row)? onRejected,
  }) async {
    var accepted = false;
    for (final row in rows) {
      try {
        await send(row);
        accepted = true;
      } on ApiException catch (e) {
        if (canRetry(e)) return accepted;
        // E.g. the entry no longer exists: retrying can never succeed.
        debugPrint('SyncManager: dropping rejected item $row: $e');
        onRejected?.call(row);
      } catch (e) {
        debugPrint('SyncManager: sending failed, will retry: $e');
        return accepted;
      }
      await remove(row);
    }
    return accepted;
  }

  Future<void> _sendLessonReviews() async {
    await _sendAll(
      await LocalDbService.getUnsyncedLessonReviews(),
      send: (row) => ApiService.updateLessonLastReviewed(row['date'] as String,
          timestamp: row['last_reviewed'] as String),
      remove: (row) => LocalDbService.markLessonReviewSynced(
          row['date'] as String, row['last_reviewed'] as String),
    );
  }

  Future<void> _sendDiaryEntries() async {
    final added = await _sendAll(
      await LocalDbService.getUnsyncedDiaryEntries(),
      send: (row) => ApiService.addSentences(
          row['date'] as String, row['sentences'] as List<String>),
      remove: (row) => LocalDbService.markDiarySynced(row['id'] as int),
    );
    // Saving an entry offline promised a lesson for it.
    if (added) GenerationManager.instance.start();
  }

  final Map<int, ScoreOutcome> _scoreOutcomes = {};

  Future<void> _sendScores() async {
    await _sendAll(
      await LocalDbService.getUnsyncedScores(),
      send: (row) async {
        final result = await ApiService.scoreEntry(
          row['date'] as String,
          row['entry_index'] as int,
          row['score'] as int,
          scoredAt: DateTime.tryParse(row['scored_at'] as String? ?? ''),
        );
        final reviewing = result['reviewing'] as Map<String, dynamic>?;
        _scoreOutcomes[row['id'] as int] = (
          status: ScoreStatus.sent,
          intervalDays: reviewing?['interval_days'] as int?,
        );
      },
      remove: (row) => LocalDbService.markScoreSynced(row['id'] as int),
      onRejected: (row) => _scoreOutcomes[row['id'] as int] =
          (status: ScoreStatus.rejected, intervalDays: null),
    );
  }

  Future<void> _sendTrials() async {
    await _sendAll(
      await LocalDbService.getUnsyncedTrials(),
      send: (row) => ApiService.saveTrials(row['date'] as String,
          row['sentences'] as List<String>?, row['trials'] as List<String>),
      remove: (row) => LocalDbService.markTrialSynced(row['id'] as int),
    );
  }

  /// Stores a review score on the device, then sends it if possible.
  Future<ScoreOutcome> submitScore({
    required String date,
    required int entryIndex,
    required int score,
  }) async {
    final id = await LocalDbService.saveSrsScore(
        date: date, entryIndex: entryIndex, score: score);
    if (isOnline) await flushPending();
    return _scoreOutcomes.remove(id) ??
        (status: ScoreStatus.queued, intervalDays: null);
  }

  /// Records that a lesson was listened to.
  Future<void> recordLessonPlay(String date) async {
    await LocalDbService.saveLessonLastReviewed(
        date, DateTime.now().toUtc().toIso8601String());
    if (isOnline) await flushPending();
  }

  // ── Lesson downloads ────────────────────────────────────────────────────────

  void cancel() {
    _cancelled = true;
  }

  Future<void> syncLesson(String base, {String? date}) => _sync(
        download: () => SyncService.syncLesson(base,
            onProgressCount: _onProgress, isCancelled: () => _cancelled),
        dates: () async => [if (date != null) date],
      );

  Future<void> syncAll() => _sync(
        download: () => SyncService.syncFromServer(
            onProgressCount: _onProgress, isCancelled: () => _cancelled),
        dates: () async => [
          for (final lesson in await ApiService.getLessons())
            if ((lesson['date'] as String? ?? '').isNotEmpty)
              lesson['date'] as String
        ],
      );

  /// Downloads audio, then the text of [dates].  On web both are read from the
  /// server when needed, so there is nothing to do.
  Future<void> _sync({
    required Future<int> Function() download,
    required Future<List<String>> Function() dates,
  }) async {
    if (isSyncing || kIsWeb) return;
    _cancelled = false;
    current = total = 0;
    _setPhase(SyncPhase.preparing);
    try {
      await flushPending();
      final count = await download();
      if (!_cancelled) {
        _setPhase(SyncPhase.cachingText);
        await _cacheText(dates);
      }
      current = count;
      _setPhase(_cancelled ? SyncPhase.cancelled : SyncPhase.done);
    } catch (e) {
      error = e.toString();
      _setPhase(SyncPhase.failed);
    }
  }

  void _onProgress(int done, int of) {
    current = done;
    total = of;
    _setPhase(SyncPhase.downloading);
  }

  /// Best effort: a lesson's text is loaded again when it is opened.
  Future<void> _cacheText(Future<List<String>> Function() dates) async {
    final client = http.Client();
    try {
      for (final date in await dates()) {
        if (_cancelled) return;
        try {
          await LocalDbService.saveDayCache(
              date, await ApiService.getDayData(date, client: client));
        } catch (e) {
          debugPrint('SyncManager: no text for $date: $e');
        }
      }
    } catch (e) {
      debugPrint('SyncManager: could not list the lessons: $e');
    } finally {
      client.close();
    }
  }

  void _setPhase(SyncPhase value) {
    phase = value;
    notifyListeners();
    _dismissTimer?.cancel();
    if (!isSyncing) {
      _dismissTimer = Timer(const Duration(seconds: 6), dismiss);
    }
  }

  /// Hides the result of the last download.
  void dismiss() {
    if (isSyncing || phase == SyncPhase.idle) return;
    _dismissTimer?.cancel();
    phase = SyncPhase.idle;
    notifyListeners();
  }
}
