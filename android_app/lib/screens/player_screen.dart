import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/app_settings.dart';
import '../services/local_db_service.dart';
import '../services/sync_manager.dart';
import '../services/sync_service.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../utils/lesson_info.dart';
import '../widgets/app_page.dart';
import '../widgets/score_bar.dart';
import '../widgets/status_banners.dart';
import '../widgets/text_size_menu.dart';
import 'drive_mode_screen.dart';

/// What starts again when it has finished playing.
enum _Repeat { off, block, lesson }

class PlayerScreen extends StatefulWidget {
  final Map<String, dynamic> lesson;

  const PlayerScreen({super.key, required this.lesson});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  /// Safe int coercion: handles JSON values that may arrive as double (e.g.
  /// audio_timing.start_ms / end_ms stored as floats in older data).
  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.round();
    if (v is num) return v.round();
    return 0;
  }

  late final AudioPlayer _player;
  bool _audioReady = false;
  bool _audioLoading = true;
  StreamSubscription<Duration>? _positionSub;

  /// Variant names in canonical order.
  late List<String> _variantNames;
  late String _currentVariant;
  late Map<String, dynamic> _variants;
  String _kwQuestion = 'SPØRSMÅL:';
  String _kwAnswer = 'SVAR:';

  String? _lessonDate; // YYYY-MM-DD

  /// The whole day as the server sent it, with all variants.
  Map<String, dynamic>? _dayData;

  /// Shows the diary text instead of the lesson.
  bool _showDiary = false;

  _Repeat _repeat = _Repeat.off;
  // Auto-cycle through all variants when playback completes
  bool _cycleVariants = false;
  // Drive Mode
  bool _driveModeAvailable = false;
  int _driveModePauseMs = 600;
  // Canonical variant order — must match the capitalized keys from the API
  // (variant_display = variant.lstrip("_").title() in webapp.py)
  static const _kCanonicalOrder = ['Original', 'Enhanced', 'Present', 'Future'];

  // Sentence timing + highlighting
  List<Map<String, dynamic>> _sentenceEntries = [];
  // Flat list of timed segments: {entryIdx, qaIdx (-1=sentence), isQuestion, timing}
  List<Map<String, dynamic>> _segments = [];
  // Entry-level spans covering the full block (sentence → last answer)
  Map<int, Map<String, int>> _entrySpans = {};
  // First Q/A segment start_ms per entry — used to clear sticky state on backward seek
  Map<int, int> _firstQaStarts = {};
  int _activeEntryIndex = -1;
  int _activeQaIndex = -1; // -1 = sentence is active
  bool _activeIsQuestion = false;
  // Sticky: keep last Q/A highlighted during inter-segment pauses
  int _stickyQaIndex = -1;
  bool _stickyIsQuestion = false;
  int _stickyEntryIndex = -1;
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _sentenceKeys = {};
  // Keys for individual Q/A rows: "${entryIdx}_${qaIdx}_q" / "_a"
  final Map<String, GlobalKey> _qaKeys = {};

  // Translation toggle — set of entry indices whose translation is revealed
  final Set<int> _expandedTranslations = {};

  // The score buttons are for this entry: the last one that was heard.
  int _scoreTarget = -1;
  final Set<int> _scoredEntries = {};

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _variants = widget.lesson['variants'] as Map<String, dynamic>? ?? {};
    _variantNames = [
      ..._kCanonicalOrder.where(_variants.containsKey),
      ..._variants.keys.where((v) => !_kCanonicalOrder.contains(v)),
    ];
    _currentVariant = _variantNames.isEmpty ? '' : _variantNames.first;
    _lessonDate = lessonDate(widget.lesson);

    _loadPreferences().then((_) {
      if (mounted) _loadVariant(_currentVariant);
    });

    // Reports a completion once, unlike a StreamBuilder that is rebuilt.
    _player.processingStateStream.distinct().listen((state) {
      if (state == ProcessingState.completed) _onPlaybackCompleted();
    });

    SyncManager.instance.addListener(_onSyncChanged);
  }

  void _onSyncChanged() {
    if (!SyncManager.instance.isSyncing && mounted) {
      // After sync completes: only try to load audio if it wasn't ready.
      // Never reload or clear entries — they are still valid from the initial load.
      if (!_audioReady) _tryLoadAudio(_currentVariant);
    }
  }

  /// Attempt to load audio for [variantName] without touching text entries.
  Future<void> _tryLoadAudio(String variantName) async {
    final filename = _variants[variantName] as String? ?? '';
    var ready = false;
    if (filename.isNotEmpty) {
      final relPath = 'TPRS/$filename';
      try {
        // On Android: only a file that was downloaded can be played.
        if (kIsWeb || await File(await SyncService.localPath(relPath)).exists()) {
          final uri = await SyncService.audioUri(relPath);
          if (variantName != _currentVariant) return;
          await _player.setAudioSource(AudioSource.uri(uri));
          ready = true;
        }
      } catch (e) {
        debugPrint('[PlayerScreen] cannot load $relPath: $e');
      }
    }
    if (!mounted || variantName != _currentVariant) return;
    setState(() {
      _audioReady = ready;
      _audioLoading = false;
    });
    if (ready) _startPositionListener();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _kwQuestion = prefs.getString('tprs_question') ?? 'SPØRSMÅL:';
      _kwAnswer = prefs.getString('tprs_answer') ?? 'SVAR:';
      _cycleVariants = prefs.getBool('lesson_cycle_variants') ?? false;
    });
    if (prefs.getBool('lesson_loop_default') ?? false) {
      _setRepeat(_Repeat.lesson);
    }
    // Fire-and-forget: config is only needed for Drive Mode; must not block
    // text loading (which hits local SQLite cache and should be instant).
    _fetchAppConfig();
  }

  Future<void> _fetchAppConfig() async {
    try {
      final cfg = await ApiService.fetchAppConfig();
      if (mounted) {
        setState(() {
          _driveModeAvailable = cfg['drive_mode_available'] as bool? ?? false;
          _driveModePauseMs =
              (cfg['pause_between_sentences_duration'] as num?)?.toInt() ?? 600;
        });
      }
    } catch (_) {
      // Drive Mode unavailable if config fetch fails
    }
  }

  void _setRepeat(_Repeat value) {
    setState(() => _repeat = value);
    _player.setLoopMode(
        value == _Repeat.lesson ? LoopMode.one : LoopMode.off);
    if (value == _Repeat.block && _activeEntryIndex >= 0) {
      _scrollToSentence(_activeEntryIndex);
    }
  }

  void _trackLessonPlay() {
    final date = _lessonDate;
    if (date != null) SyncManager.instance.recordLessonPlay(date);
  }

  Future<void> _loadVariant(String variantName) async {
    setState(() {
      _currentVariant = variantName;
      _audioReady = false;
      _audioLoading = true;
      _scoreTarget = -1;
      _expandedTranslations.clear();
    });
    _positionSub?.cancel();
    if (_dayData == null) {
      _loadDay();
    } else {
      _applyEntries();
    }
    await _player.stop();

    // Best effort: the file may not be downloaded yet.
    await _tryLoadAudio(variantName);
  }

  /// Shows the lesson's text from the device at once, then from the server.
  Future<void> _loadDay() async {
    final date = _lessonDate;
    if (date == null) return;
    try {
      _setDay(await LocalDbService.getDayCache(date));
    } catch (e) {
      debugPrint('[PlayerScreen] unreadable day cache: $e');
    }
    try {
      final day = await ApiService.getDayData(date);
      await LocalDbService.saveDayCache(date, day);
      _setDay(day);
    } catch (e) {
      debugPrint('[PlayerScreen] server unreachable, using the cache: $e');
    }
  }

  void _setDay(Map<String, dynamic>? day) {
    if (!mounted || day == null) return;
    _dayData = day;
    _applyEntries();
  }

  /// Takes the entries of the current variant out of the day.
  void _applyEntries() {
    final variantKey = _variantToApiKey(_currentVariant);
    final entries = [
      for (final em in (_dayData?['entries'] as List? ?? [])
          .cast<Map<String, dynamic>>())
        () {
          final lessonsMap = em['lessons'] as Map<String, dynamic>? ?? {};
          final lesson =
              lessonsMap[variantKey] as Map<String, dynamic>? ?? {};
          return <String, dynamic>{
            'index': em['index'],
            'sentence': lesson['sentence'] ?? '',
            'sentence_input': lesson['sentence_input'] ?? '',
            'sentence_audio_path': lesson['sentence_audio_path'] ?? '',
            'sentence_input_language_audio_path':
                lesson['sentence_input_language_audio_path'] ?? '',
            'input_language_sentence': em['input_language_sentence'] ?? '',
            'output_language_translation':
                em['output_language_translation'] ?? '',
            'audio_timing': lesson['audio_timing'],
            'qa': lesson['qa'] ?? [],
          };
        }(),
    ];
    setState(() {
      _sentenceEntries = entries;
      _activeEntryIndex = -1;
      _activeQaIndex = -1;
      _activeIsQuestion = false;
      _stickyQaIndex = -1;
      _stickyIsQuestion = false;
      _stickyEntryIndex = -1;
      _sentenceKeys.clear();
      _qaKeys.clear();
      for (var i = 0; i < entries.length; i++) {
        _sentenceKeys[i] = GlobalKey();
        final qa = entries[i]['qa'] as List<dynamic>? ?? [];
        for (var j = 0; j < qa.length; j++) {
          _qaKeys['${i}_${j}_q'] = GlobalKey();
          _qaKeys['${i}_${j}_a'] = GlobalKey();
        }
      }
    });
    _buildSegmentList();
  }

  String _variantToApiKey(String variantName) {
    return variantName.toLowerCase();
  }

  Future<void> _enterDriveMode() async {
    if (_sentenceEntries.isEmpty) return;
    final l10n = AppLocalizations.of(context);

    // Check if Input Language audio paths are present in loaded entries
    final hasInputAudio = _sentenceEntries.any((e) =>
        (e['sentence_input_language_audio_path'] as String?)?.isNotEmpty ==
        true);

    if (!hasInputAudio) {
      // Check if drive mode is even configured on server
      if (!_driveModeAvailable) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.driveModeConfigMissing)),
          );
        }
        return;
      }

      // Offer to trigger generation
      bool confirmed = false;
      if (mounted) {
        confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(l10n.driveModeGenerateTitle),
                content: Text(l10n.driveModeGenerateBody),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child:
                        Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.driveModeGenerateConfirm),
                  ),
                ],
              ),
            ) ??
            false;
      }

      if (!confirmed || !mounted) return;

      // Trigger generation
      try {
        await ApiService.triggerDriveModeAudioBackfill(date: _lessonDate);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.driveModeOfflineError)),
          );
        }
        return;
      }

      // Poll for completion via /api/generate/status — show progress dialog
      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => _DriveModeGeneratingDialog(
            onDone: () => Navigator.pop(ctx),
          ),
        );
      }

      // Get the new audio paths.
      await _loadDay();
    }

    if (!mounted || _sentenceEntries.isEmpty) return;

    // Pause current playback before entering Drive Mode to avoid overlapping audio
    if (_player.playing) {
      await _player.pause();
    }

    // Navigate to Drive Mode screen
    final variantKey = _variantToApiKey(_currentVariant);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DriveModeScreen(
          entries: List.unmodifiable(_sentenceEntries),
          variantKey: variantKey,
          lessonTitle: _title,
          pauseMs: _driveModePauseMs,
          lessonDate: _lessonDate,
        ),
      ),
    );
  }

  void _buildSegmentList() {
    final segs = <Map<String, dynamic>>[];
    final spans = <int, Map<String, int>>{}; // entryIdx → {start, end}
    final firstQaStarts =
        <int, int>{}; // entryIdx → start_ms of first Q/A segment

    for (var i = 0; i < _sentenceEntries.length; i++) {
      final entry = _sentenceEntries[i];
      final st = entry['audio_timing'] as Map<String, dynamic>?;
      int blockStart = _toInt(st?['start_ms']);
      int blockEnd = _toInt(st?['end_ms']);

      if (st != null && blockEnd > 0) {
        segs.add(
            {'entryIdx': i, 'qaIdx': -1, 'isQuestion': false, 'timing': st});
      }
      final qa = (entry['qa'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      for (var j = 0; j < qa.length; j++) {
        final qt = qa[j]['question_timing'] as Map<String, dynamic>?;
        if (qt != null && _toInt(qt['end_ms']) > 0) {
          segs.add(
              {'entryIdx': i, 'qaIdx': j, 'isQuestion': true, 'timing': qt});
          final start = _toInt(qt['start_ms']);
          final end = _toInt(qt['end_ms']);
          if (end > blockEnd) blockEnd = end;
          if (!firstQaStarts.containsKey(i) || start < firstQaStarts[i]!) {
            firstQaStarts[i] = start;
          }
        }
        final at = qa[j]['answer_timing'] as Map<String, dynamic>?;
        if (at != null && _toInt(at['end_ms']) > 0) {
          segs.add(
              {'entryIdx': i, 'qaIdx': j, 'isQuestion': false, 'timing': at});
          final end = _toInt(at['end_ms']);
          if (end > blockEnd) blockEnd = end;
        }
      }
      if (blockEnd > 0) spans[i] = {'start': blockStart, 'end': blockEnd};
    }
    _segments = segs;
    _entrySpans = spans;
    _firstQaStarts = firstQaStarts;
  }

  void _startPositionListener() {
    _positionSub?.cancel();
    _positionSub = _player.positionStream.listen((pos) {
      if (!mounted) return;
      final ms = pos.inMilliseconds;

      // Block repeat: go back when the current block has finished.
      if (_repeat == _Repeat.block && _activeEntryIndex >= 0) {
        final span = _entrySpans[_activeEntryIndex];
        if (span != null && ms >= span['end']!) {
          _restartBlock(_activeEntryIndex);
          return;
        }
      }

      // Container highlight: based on full entry block span (stays on during pauses)
      int entryIdx = -1;
      for (final e in _entrySpans.entries) {
        if (ms >= e.value['start']! && ms < e.value['end']!) {
          entryIdx = e.key;
          break;
        }
      }

      // Fine-grained: which specific segment (sentence/Q/A) is playing
      int qaIdx = -1;
      bool isQ = false;
      for (final seg in _segments) {
        final t = seg['timing'] as Map<String, dynamic>;
        final start = _toInt(t['start_ms']);
        final end = _toInt(t['end_ms']);
        if (end > start && ms >= start && ms < end) {
          qaIdx = seg['qaIdx'] as int;
          isQ = seg['isQuestion'] as bool;
          break;
        }
      }

      // Sticky: during pauses between Q/A segments, keep the last Q/A highlighted
      // instead of reverting to the sentence.
      if (qaIdx >= 0) {
        // A real segment is active — update sticky state
        _stickyQaIndex = qaIdx;
        _stickyIsQuestion = isQ;
        _stickyEntryIndex = entryIdx;
      } else if (entryIdx >= 0 &&
          entryIdx == _stickyEntryIndex &&
          _stickyQaIndex >= 0) {
        // In a pause within the same entry — hold last Q/A bold, BUT only if we
        // are past the first Q/A start.
        final firstQaStart = _firstQaStarts[entryIdx];
        if (firstQaStart != null && ms >= firstQaStart) {
          qaIdx = _stickyQaIndex;
          isQ = _stickyIsQuestion;
        } else {
          _stickyQaIndex = -1;
          _stickyIsQuestion = false;
        }
      } else if (entryIdx != _stickyEntryIndex) {
        // Moved to a new entry — reset sticky
        _stickyQaIndex = -1;
        _stickyIsQuestion = false;
        _stickyEntryIndex = entryIdx;
      }

      if (entryIdx != _activeEntryIndex ||
          qaIdx != _activeQaIndex ||
          isQ != _activeIsQuestion) {
        final prevEntryIdx = _activeEntryIndex;
        final prevQaIdx = _activeQaIndex;
        final prevIsQ = _activeIsQuestion;
        setState(() {
          _activeEntryIndex = entryIdx;
          _activeQaIndex = qaIdx;
          _activeIsQuestion = isQ;
          if (entryIdx >= 0) _scoreTarget = entryIdx;
        });
        // New sentence block → center on the sentence container
        if (entryIdx >= 0 && entryIdx != prevEntryIdx) {
          _scrollToSentence(entryIdx);
        } else if (entryIdx >= 0 &&
            qaIdx >= 0 &&
            (qaIdx != prevQaIdx || isQ != prevIsQ)) {
          // Q/A changed within same block → center on the active Q or A row
          _scrollToQA(entryIdx, qaIdx, isQ);
        }
      }
    });
  }

  void _scrollToSentence(int idx) {
    final key = _sentenceKeys[idx];
    if (key == null) return;
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.08,
    );
  }

  void _scrollToQA(int entryIdx, int qaIdx, bool isQuestion) {
    final mapKey = '${entryIdx}_${qaIdx}_${isQuestion ? 'q' : 'a'}';
    final key = _qaKeys[mapKey];
    if (key == null) return;
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: 0.5,
    );
  }

  void _prevBlock() {
    final ms = _player.position.inMilliseconds;
    int? target;
    for (final e in _entrySpans.entries) {
      final start = e.value['start']!;
      if (start < ms - 500) {
        if (target == null || start > _entrySpans[target]!['start']!) {
          target = e.key;
        }
      }
    }
    final seekMs = target != null ? _entrySpans[target]!['start']! : 0;
    _player.seek(Duration(milliseconds: seekMs));
    if (target != null) _scrollToSentence(target);
  }

  void _nextBlock() {
    final ms = _player.position.inMilliseconds;
    int? target;
    for (final e in _entrySpans.entries) {
      final start = e.value['start']!;
      if (start > ms) {
        if (target == null || start < _entrySpans[target]!['start']!) {
          target = e.key;
        }
      }
    }
    if (target == null) return;
    _player.seek(Duration(milliseconds: _entrySpans[target]!['start']!));
    _scrollToSentence(target);
  }

  void _restartBlock(int entryIndex) {
    _player.seek(Duration(milliseconds: _entrySpans[entryIndex]!['start']!));
    setState(() {
      _activeQaIndex = -1;
      _activeIsQuestion = false;
      _stickyQaIndex = -1;
      _stickyIsQuestion = false;
      _stickyEntryIndex = entryIndex;
    });
    _scrollToSentence(entryIndex);
  }

  void _toggleCycleVariants() async {
    setState(() => _cycleVariants = !_cycleVariants);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('lesson_cycle_variants', _cycleVariants);
  }

  Future<void> _onPlaybackCompleted() async {
    if (!mounted) return;
    // The last block can end together with the recording.
    if (_repeat == _Repeat.block && _entrySpans.containsKey(_scoreTarget)) {
      _restartBlock(_scoreTarget);
      return;
    }
    final next = _variantNames.indexOf(_currentVariant) + 1;
    if (!_cycleVariants || next >= _variantNames.length) return;
    await _loadVariant(_variantNames[next]);
    if (mounted && _audioReady) _player.play();
  }

  void _triggerSync() {
    SyncManager.instance
        .syncLesson(widget.lesson['base'] as String? ?? '', date: _lessonDate);
  }

  @override
  void dispose() {
    SyncManager.instance.removeListener(_onSyncChanged);
    _positionSub?.cancel();
    _player.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── TPRS renderer ─────────────────────────────────────────────────────────────

  Widget _buildTprsContent() {
    if (_sentenceEntries.isNotEmpty) {
      return _buildStructuredContent();
    }
    return EmptyState(
      icon: Icons.menu_book_outlined,
      message: AppLocalizations.of(context).contentNotAvailable,
    );
  }

  Widget _buildStructuredContent() {
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fontSize = 15 * AppSettings.instance.textScale;
    return SelectionArea(
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _sentenceEntries.length,
        itemBuilder: (ctx, i) {
          final entry = _sentenceEntries[i];
          final isEntryActive = i == _activeEntryIndex;
          final isSentenceActive = isEntryActive && _activeQaIndex == -1;
          final isExpanded = _expandedTranslations.contains(i);
          final isScored = _scoredEntries.contains(i);
          final sentence = entry['sentence'] as String? ?? '';
          final sentenceInput = entry['sentence_input'] as String? ?? '';
          final inputSentence =
              entry['input_language_sentence'] as String? ?? '';
          final displayInput = (_currentVariant.toLowerCase() != 'original' &&
                  sentenceInput.isNotEmpty)
              ? sentenceInput
              : inputSentence;
          final outputTranslation =
              entry['output_language_translation'] as String? ?? '';
          final qa = (entry['qa'] as List?)?.cast<Map<String, dynamic>>() ?? [];

          return Container(
            key: _sentenceKeys[i],
            margin: const EdgeInsets.only(bottom: 16),
            decoration: isEntryActive
                ? BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: scheme.primary.withValues(alpha: 0.35)),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isExpanded) {
                        _expandedTranslations.remove(i);
                      } else {
                        _expandedTranslations.add(i);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            sentence.isNotEmpty ? sentence : inputSentence,
                            style: TextStyle(
                              color: colors.sentence,
                              fontWeight: isSentenceActive
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: fontSize + 1,
                            ),
                          ),
                        ),
                        Icon(
                          isExpanded ? Icons.visibility : Icons.visibility_off,
                          size: 16,
                          color: scheme.outline,
                        ),
                        if (isScored) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.check_circle,
                              size: 14, color: colors.success),
                        ],
                      ],
                    ),
                  ),
                ),
                if (isExpanded &&
                    (displayInput.isNotEmpty || outputTranslation.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (displayInput.isNotEmpty)
                          Text(
                            displayInput,
                            style: TextStyle(
                              fontSize: fontSize - 1,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (_currentVariant.toLowerCase() == 'original' &&
                            outputTranslation.isNotEmpty &&
                            outputTranslation != sentence)
                          Text(
                            outputTranslation,
                            style: TextStyle(
                              fontSize: fontSize - 1,
                              color: colors.translation,
                            ),
                          ),
                      ],
                    ),
                  ),
                ...qa.asMap().entries.map((e) {
                  final j = e.key;
                  final qaPair = e.value;
                  final question = qaPair['question'] as String? ?? '';
                  final answer = qaPair['answer'] as String? ?? '';
                  final questionInput =
                      qaPair['question_input'] as String? ?? '';
                  final answerInput = qaPair['answer_input'] as String? ?? '';
                  final isQActive =
                      isEntryActive && _activeQaIndex == j && _activeIsQuestion;
                  final isAActive = isEntryActive &&
                      _activeQaIndex == j &&
                      !_activeIsQuestion &&
                      _activeQaIndex >= 0;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyedSubtree(
                          key: _qaKeys['${i}_${j}_q'],
                          child: Text(
                            '$_kwQuestion $question',
                            style: TextStyle(
                              color: colors.question,
                              fontWeight: isQActive
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: fontSize,
                            ),
                          ),
                        ),
                        if (isExpanded && questionInput.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 1),
                            child: Text(
                              questionInput,
                              style: TextStyle(
                                fontSize: fontSize - 2,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        KeyedSubtree(
                          key: _qaKeys['${i}_${j}_a'],
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(
                              '$_kwAnswer $answer',
                              style: TextStyle(
                                color: colors.answer,
                                fontWeight: isAActive
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                fontSize: fontSize,
                              ),
                            ),
                          ),
                        ),
                        if (isExpanded && answerInput.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 16, bottom: 1),
                            child: Text(
                              answerInput,
                              style: TextStyle(
                                fontSize: fontSize - 2,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 4),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Scoring ───────────────────────────────────────────────────────────────────

  Future<void> _scoreEntry(int score) async {
    final date = _lessonDate;
    if (date == null) return;
    final l10n = AppLocalizations.of(context);
    final target = _scoreTarget;
    setState(() => _scoredEntries.add(target));
    final outcome = await SyncManager.instance.submitScore(
      date: date,
      entryIndex: _sentenceEntries[target]['index'] as int? ?? target + 1,
      score: score,
    );
    if (!mounted || showScoreProblem(context, outcome)) return;
    final days = outcome.intervalDays;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(days == null
          ? l10n.markedScore(l10n.scoreLabel(score))
          : l10n.markedScoreWithInterval(l10n.scoreLabel(score), days)),
      duration: const Duration(seconds: 2),
    ));
  }

  // ── Diary text ────────────────────────────────────────────────────────────────

  Widget _buildDiaryContent() {
    final lines = [
      for (final e in _sentenceEntries)
        if ((e['input_language_sentence'] as String).isNotEmpty)
          e['input_language_sentence'] as String
    ];
    if (lines.isEmpty) {
      return EmptyState(
        icon: Icons.menu_book_outlined,
        message: AppLocalizations.of(context).contentNotAvailable,
      );
    }
    return SelectionArea(
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: lines.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => Text(
          '${i + 1}. ${lines[i]}',
          style: TextStyle(
              fontSize: 15 * AppSettings.instance.textScale, height: 1.5),
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  String get _title {
    final title = lessonTitle(widget.lesson);
    return title.isEmpty ? (_lessonDate ?? '') : title;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppSettings.instance,
        builder: (context, _) => Scaffold(
          appBar: _buildAppBar(context),
          body: ContentWidth(
            child: Column(
              children: [
                const SyncBanner(),
                if (_variantNames.isNotEmpty) _buildVariantPicker(),
                Expanded(
                  child:
                      _showDiary ? _buildDiaryContent() : _buildTprsContent(),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomBar(context),
        ),
      );

  /// A title bar that is as high as the whole title needs.
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleMedium!;
    final dateStyle = theme.textTheme.bodySmall!
        .copyWith(color: theme.colorScheme.onSurfaceVariant);
    final scaler = MediaQuery.textScalerOf(context);

    // Next to the title: the back button, two actions and some space.
    final width = MediaQuery.sizeOf(context).width - 56 - 2 * 48 - 24;
    final painter = TextPainter(
      text: TextSpan(text: _title, style: titleStyle),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout(maxWidth: width);
    final height = painter.height + scaler.scale(dateStyle.fontSize!) * 1.5 + 16;
    painter.dispose();

    return AppBar(
      leading: homeButton(context),
      toolbarHeight: height < kToolbarHeight ? kToolbarHeight : height,
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_title,
              style: titleStyle, softWrap: true, overflow: TextOverflow.visible),
          if (lessonTitle(widget.lesson).isNotEmpty)
            Text(formatDay(context, _lessonDate), style: dateStyle),
        ],
      ),
      actions: [
        IconButton(
          tooltip: l10n.driveModeTooltip,
          icon: const Icon(Icons.directions_car_outlined),
          onPressed: _sentenceEntries.isEmpty ? null : _enterDriveMode,
        ),
        PopupMenuButton<VoidCallback>(
          onSelected: (action) => action(),
          itemBuilder: (context) => [
            CheckedPopupMenuItem(
              value: _toggleCycleVariants,
              checked: _cycleVariants,
              child: Text(l10n.settingsAutoCycleVariants),
            ),
            if (!kIsWeb)
              PopupMenuItem(
                value: _triggerSync,
                enabled: !SyncManager.instance.isSyncing,
                child: Text(l10n.syncThisLesson),
              ),
            const PopupMenuDivider(),
            ...textSizeMenuItems(context),
          ],
        ),
      ],
    );
  }

  Widget _buildVariantPicker() {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 4)),
              ),
              segments: [
                for (final name in _variantNames)
                  ButtonSegment(
                    value: name,
                    label: Text(
                      l10n.variantName(name),
                      style: const TextStyle(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              selected: {_currentVariant},
              onSelectionChanged: (selection) {
                _showDiary = false;
                _loadVariant(selection.first);
              },
            ),
          ),
          IconButton(
            tooltip: l10n.showDiaryText,
            isSelected: _showDiary,
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            onPressed: () => setState(() => _showDiary = !_showDiary),
          ),
        ],
      ),
    );
  }

  // ── Playback controls ─────────────────────────────────────────────────────────

  Widget _buildBottomBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = _sentenceEntries.length;
    final canScore =
        _lessonDate != null && _scoreTarget >= 0 && _scoreTarget < count;
    return Material(
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        // As high as its content: Scaffold would let it fill the screen.
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_audioReady && !_audioLoading)
                    _buildAudioMissing()
                  else ...[
                    Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(
                            canScore ? '${_scoreTarget + 1}/$count' : '–/$count',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        Expanded(
                          child:
                              ScoreBar(onScore: canScore ? _scoreEntry : null),
                        ),
                      ],
                    ),
                    _buildSeekBar(),
                  ],
                  _buildButtons(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAudioMissing() {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: SyncManager.instance,
      builder: (_, __) => Notice(
        kIsWeb
            ? l10n.audioUnavailable
            : SyncManager.instance.isSyncing
                ? l10n.downloadingAudioWait
                : l10n.audioNotDownloaded,
        warning: true,
      ),
    );
  }

  Widget _buildSeekBar() {
    final timeStyle = Theme.of(context).textTheme.bodySmall;
    // The length can arrive while the position stands still.
    return StreamBuilder<Duration?>(
      stream: _player.durationStream,
      builder: (_, durationSnapshot) => StreamBuilder<Duration>(
        stream: _player.positionStream,
        builder: (_, snapshot) {
        final position = snapshot.data ?? Duration.zero;
        final duration = durationSnapshot.data ?? Duration.zero;
        final total = duration.inMilliseconds;
        return Row(
          children: [
            Text(_formatDuration(position), style: timeStyle),
            Expanded(
              child: SizedBox(
                height: 32,
                child: Slider(
                  value: total > 0
                      ? (position.inMilliseconds / total).clamp(0.0, 1.0)
                      : 0,
                  onChanged: _audioReady
                      ? (v) => _player.seek(
                          Duration(milliseconds: (v * total).round()))
                      : null,
                ),
              ),
            ),
            Text(_formatDuration(duration), style: timeStyle),
          ],
        );
      },
      ),
    );
  }

  void _skip(int seconds) {
    final target = _player.position + Duration(seconds: seconds);
    final end = _player.duration ?? target;
    _player.seek(target < Duration.zero
        ? Duration.zero
        : target > end
            ? end
            : target);
  }

  Widget _buildButtons() {
    final l10n = AppLocalizations.of(context);
    final hasBlocks = _audioReady && _entrySpans.isNotEmpty;
    final (repeatIcon, repeatLabel, nextRepeat) = switch (_repeat) {
      _Repeat.off => (Icons.repeat, l10n.repeatOff, _Repeat.block),
      _Repeat.block => (Icons.repeat_one, l10n.repeatBlock, _Repeat.lesson),
      _Repeat.lesson => (Icons.repeat_on, l10n.repeatLesson, _Repeat.off),
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: l10n.previousBlock,
          icon: const Icon(Icons.skip_previous),
          onPressed: hasBlocks ? _prevBlock : null,
        ),
        IconButton(
          tooltip: l10n.back10Seconds,
          icon: const Icon(Icons.replay_10),
          onPressed: _audioReady ? () => _skip(-10) : null,
        ),
        _buildPlayButton(),
        IconButton(
          tooltip: l10n.forward10Seconds,
          icon: const Icon(Icons.forward_10),
          onPressed: _audioReady ? () => _skip(10) : null,
        ),
        IconButton(
          tooltip: l10n.nextBlock,
          icon: const Icon(Icons.skip_next),
          onPressed: hasBlocks ? _nextBlock : null,
        ),
        IconButton(
          tooltip: repeatLabel,
          icon: Icon(repeatIcon),
          color: _repeat == _Repeat.off
              ? null
              : Theme.of(context).colorScheme.primary,
          onPressed: () {
            _setRepeat(nextRepeat);
            // The icons are alike: say what the button does now.
            final label = switch (nextRepeat) {
              _Repeat.off => l10n.repeatOff,
              _Repeat.block => l10n.repeatBlock,
              _Repeat.lesson => l10n.repeatLesson,
            };
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                  content: Text(label),
                  duration: const Duration(seconds: 1)));
          },
        ),
      ],
    );
  }

  Widget _buildPlayButton() {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (_, snapshot) {
        final state = snapshot.data;
        final completed = state?.processingState == ProcessingState.completed;
        final playing = (state?.playing ?? false) && !completed;
        final missing = !_audioReady && !_audioLoading;
        return IconButton.filled(
          tooltip: missing && !kIsWeb
              ? l10n.syncThisLesson
              : playing
                  ? l10n.pauseButton
                  : l10n.playButton,
          iconSize: 32,
          icon: Icon(missing && !kIsWeb
              ? Icons.download
              : completed
                  ? Icons.replay
                  : playing
                      ? Icons.pause
                      : Icons.play_arrow),
          onPressed: _audioReady
              ? () async {
                  if (playing) {
                    await _player.pause();
                    return;
                  }
                  _trackLessonPlay();
                  if (completed) await _player.seek(Duration.zero);
                  await _player.play();
                }
              : missing && !kIsWeb && !SyncManager.instance.isSyncing
                  ? _triggerSync
                  : null,
        );
      },
    );
  }
}

class _DriveModeGeneratingDialog extends StatefulWidget {
  final VoidCallback onDone;
  const _DriveModeGeneratingDialog({required this.onDone});

  @override
  State<_DriveModeGeneratingDialog> createState() =>
      _DriveModeGeneratingDialogState();
}

class _DriveModeGeneratingDialogState
    extends State<_DriveModeGeneratingDialog> {
  String _status = '';
  bool _done = false;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _poll();
  }

  Future<void> _poll() async {
    while (!_done && mounted) {
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) break;
      try {
        final result = await ApiService.pollGenerateStatus(_offset);
        final log = result['log'] as String? ?? '';
        final done = result['done'] as bool? ?? false;
        final newOffset = result['offset'] as int? ?? _offset;
        if (mounted) {
          setState(() {
            _offset = newOffset;
            if (log.isNotEmpty) {
              final lines =
                  log.split('\n').where((l) => l.trim().isNotEmpty).toList();
              if (lines.isNotEmpty) _status = lines.last;
            }
            _done = done;
          });
        }
        if (done) {
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) widget.onDone();
          break;
        }
      } catch (_) {
        await Future.delayed(const Duration(seconds: 5));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppLocalizations.of(context).driveModeGenerating),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (_status.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_status,
                style: const TextStyle(fontSize: 11),
                textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
