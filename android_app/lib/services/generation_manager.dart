import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_service.dart';

enum GenerationPhase {
  idle,
  running,
  done,

  /// The server ran, but reported that it could not create the lesson.
  failed,

  /// The server did not accept the job, or can't be reached any more.
  unavailable,
}

/// Follows lesson generation on the server, whichever screen is open.
class GenerationManager extends ChangeNotifier {
  GenerationManager._();
  static final instance = GenerationManager._();

  static const _pollInterval = Duration(seconds: 5);
  static const _finishMarker = '=== Generation finished ===';

  /// About five minutes without an answer.
  static const _maxFailedPolls = 15;

  GenerationPhase phase = GenerationPhase.idle;

  /// The server's log for the current run, for troubleshooting.
  String log = '';

  /// Why the server did not accept the job, when it said so.
  String error = '';

  bool get isRunning => phase == GenerationPhase.running;

  bool _startAgain = false;

  /// Creates the missing lessons.  When called during a run, another one
  /// follows it: the current one may have read the diary already.
  Future<void> start() async {
    if (isRunning) {
      _startAgain = true;
      return;
    }
    do {
      _startAgain = false;
      log = '';
      error = '';
      setPhase(GenerationPhase.running);
      try {
        await ApiService.triggerGenerate();
      } catch (e) {
        error = e is ApiException ? e.message : '';
        setPhase(GenerationPhase.unavailable);
        return;
      }
      final result = await _follow();
      if (!_startAgain) setPhase(result);
    } while (_startAgain);
  }

  Future<GenerationPhase> _follow() async {
    var offset = 0;
    var failedPolls = 0;
    while (true) {
      await Future.delayed(_pollInterval);
      final Map<String, dynamic> status;
      try {
        status = await ApiService.pollGenerateStatus(offset);
      } catch (e) {
        if (e is ApiException && e.statusCode == 401) {
          return GenerationPhase.unavailable;
        }
        if (++failedPolls >= _maxFailedPolls) {
          return GenerationPhase.unavailable;
        }
        continue;
      }
      failedPolls = 0;

      // An offset that goes back means that a new run emptied the log.
      final newOffset = status['offset'] as int? ?? offset;
      final chunk = status['log'] as String? ?? '';
      log = newOffset < offset ? chunk : log + chunk;
      offset = newOffset;
      notifyListeners();

      // Servers from before this field only have the marker in the log.
      final running = status['running'] as bool?;
      final finished = running == null ? log.contains(_finishMarker) : !running;
      if (finished) {
        return log.contains('ERROR: Generation failed')
            ? GenerationPhase.failed
            : GenerationPhase.done;
      }
    }
  }

  @visibleForTesting
  void setPhase(GenerationPhase value) {
    phase = value;
    notifyListeners();
  }

  void dismiss() {
    if (!isRunning) setPhase(GenerationPhase.idle);
  }
}
