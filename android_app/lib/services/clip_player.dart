import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'sync_service.dart';

/// A short recording: [key] names it on the screen, [path] is on the server.
typedef Clip = ({String key, String path});

/// Plays sentence and Q&A recordings, one at a time or in sequence.
class ClipPlayer extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  /// Changes whenever playback is started or stopped, so that an earlier
  /// [play] notices that it has been replaced.
  int _run = 0;
  bool _disposed = false;

  /// The clip that is being heard, or fetched.
  String? activeKey;
  bool loading = false;

  /// The last clip that could not be played.
  String? failedKey;

  /// Whether several clips are playing in a row.
  bool isSequence = false;

  void toggle(Clip clip) =>
      activeKey == clip.key && !isSequence ? stop() : play([clip]);

  /// Plays [clips] in order; empty paths are skipped.  With [quiet], a clip
  /// that can't be played is not reported: nobody asked for it.
  Future<void> play(List<Clip> clips, {bool quiet = false}) async {
    final run = ++_run;
    failedKey = null;
    isSequence = clips.length > 1;
    for (final clip in clips) {
      if (clip.path.isEmpty) continue;
      activeKey = clip.key;
      loading = true;
      _notify();
      try {
        // Also ends the previous clip: play() returns at once while playing.
        await _player.stop();
        final uri = await SyncService.ensureLocalAndGetUri(clip.path);
        if (run != _run) return;
        if (uri == null) throw StateError('not available offline');
        await _player.setAudioSource(AudioSource.uri(uri));
        if (run != _run) return;
        loading = false;
        _notify();
        await _player.play(); // completes at the end of the clip
      } catch (e) {
        if (run != _run) return;
        debugPrint('ClipPlayer: ${clip.path}: $e');
        if (!quiet) failedKey = clip.key;
        break;
      }
      if (run != _run) return;
    }
    activeKey = null;
    loading = false;
    isSequence = false;
    _notify();
  }

  void stop() {
    _run++;
    activeKey = null;
    loading = false;
    isSequence = false;
    _notify();
    if (!_disposed) _player.stop();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _run++;
    _disposed = true;
    _player.dispose();
    super.dispose();
  }
}
