import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/app_settings.dart';
import '../services/clip_player.dart';
import '../services/sync_manager.dart';
import '../services/sync_service.dart';
import '../theme.dart';
import '../utils/lesson_info.dart';
import '../widgets/answer_diff.dart';
import '../widgets/app_page.dart';
import '../widgets/score_bar.dart';
import '../widgets/text_size_menu.dart';

enum ReviewMode {
  /// Hear and read a sentence in the study language, recall its meaning.
  sentences,

  /// Read a sentence in the diary's language, translate it.
  translation,
}

/// Goes through the sentences that are due.  Each one is first a question;
/// the answer, and with it the score buttons, appear on request.
class ReviewScreen extends StatefulWidget {
  final ReviewMode mode;
  const ReviewScreen({super.key, required this.mode});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  static const _cacheKey = 'sentences_due_cache';
  static const _sentenceClip = 'sentence';

  List<Map<String, dynamic>> _sentences = [];
  int _index = 0;
  bool _loading = true;
  bool _unreachable = false;

  /// Whether the user has begun with the current list.
  bool _started = false;
  bool _revealed = false;
  bool _showQa = false;
  bool _downloading = false;

  /// Completes when the last score has reached the server, or was queued.
  Future<void> _lastScore = Future.value();

  final _clips = ClipPlayer();
  final _attempt = TextEditingController();
  final _attemptFocus = FocusNode();
  final _pageFocus = FocusNode();

  bool get _translating => widget.mode == ReviewMode.translation;

  Map<String, dynamic> get _item => _sentences[_index];

  static String _text(Map<String, dynamic> map, String key) =>
      map[key] as String? ?? '';

  static List<Map<String, dynamic>> _qaOf(Map<String, dynamic> item) =>
      (item['qa'] as List?)?.cast<Map<String, dynamic>>() ?? [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _clips.dispose();
    _attempt.dispose();
    _attemptFocus.dispose();
    _pageFocus.dispose();
    super.dispose();
  }

  // ── Loading ─────────────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _unreachable = false;
      _started = false;
      _sentences = [];
      _index = 0;
      _resetCard();
    });

    // Show what is on the device at once.
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      try {
        _show((jsonDecode(cached) as List).cast<Map<String, dynamic>>());
      } catch (_) {
        // Unreadable cache: the server's answer replaces it.
      }
    }

    try {
      final due = await ApiService.getDueSentences(limit: 20);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _unreachable = false;
      });
      // Never swap the list under a user who is already working on it.
      if (_started) return;
      if (due.isEmpty) {
        _clips.stop();
        setState(() => _sentences = []);
      } else {
        _show(due);
      }
      await prefs.setString(_cacheKey, jsonEncode(due));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _unreachable = true;
      });
    }
  }

  void _show(List<Map<String, dynamic>> sentences) {
    if (!mounted || sentences.isEmpty) return;
    String id(Map<String, dynamic> s) => '${s['date']}/${s['entry_index']}';
    final sameCard =
        _sentences.isNotEmpty && id(_sentences.first) == id(sentences.first);
    setState(() {
      _sentences = sentences;
      _index = 0;
      _loading = false;
    });
    if (!sameCard) _presentCard();
  }

  void _resetCard() {
    _revealed = false;
    _showQa = false;
    _attempt.clear();
  }

  void _presentCard() {
    if (_translating) {
      _attemptFocus.requestFocus();
    } else {
      _pageFocus.requestFocus();
      _playSentence(quiet: true);
    }
  }

  void _playSentence({bool quiet = false}) => _clips.play(
        [(key: _sentenceClip, path: _text(_item, 'sentence_audio_path'))],
        quiet: quiet,
      );

  // ── Actions ─────────────────────────────────────────────────────────────────

  void _reveal() {
    if (_revealed || _sentences.isEmpty) return;
    setState(() {
      _revealed = true;
      _started = true;
    });
    _pageFocus.requestFocus(); // closes the keyboard; digits now score
    if (_translating) _playSentence(quiet: true);
  }

  void _score(int score) {
    if (!_revealed) return;
    final item = _item;
    _lastScore = SyncManager.instance
        .submitScore(
      date: _text(item, 'date'),
      entryIndex: item['entry_index'] as int? ?? 0,
      score: score,
    )
        .then((outcome) {
      if (!mounted) return;
      if (outcome.status == ScoreStatus.rejected) {
        showScoreProblem(context, outcome);
      } else {
        // The notice at the top says it: a message would cover the buttons.
        setState(() => _unreachable = outcome.status == ScoreStatus.queued);
      }
    });
    _forget(item);
    _next();
  }

  /// Takes a scored sentence out of the list kept for offline use.
  Future<void> _forget(Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final cached = (jsonDecode(prefs.getString(_cacheKey) ?? '[]') as List)
          .cast<Map<String, dynamic>>()
        ..removeWhere((s) =>
            s['date'] == item['date'] &&
            s['entry_index'] == item['entry_index']);
      await prefs.setString(_cacheKey, jsonEncode(cached));
    } catch (_) {
      await prefs.remove(_cacheKey);
    }
  }

  Future<void> _next() async {
    _clips.stop();
    if (_index < _sentences.length - 1) {
      setState(() {
        _index++;
        _started = true;
        _resetCard();
      });
      _presentCard();
      return;
    }
    // The next batch must not contain what was just scored.
    setState(() => _loading = true);
    await _lastScore.timeout(const Duration(seconds: 8), onTimeout: () {});
    if (mounted) await _load();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _pageFocus.hasPrimaryFocus == false) {
      return KeyEventResult.ignored;
    }
    if (!_revealed) {
      if (event.logicalKey != LogicalKeyboardKey.space &&
          event.logicalKey != LogicalKeyboardKey.enter) {
        return KeyEventResult.ignored;
      }
      _reveal();
      return KeyEventResult.handled;
    }
    final choice = ['1', '2', '3', '4'].indexOf(event.character ?? '');
    if (choice < 0) return KeyEventResult.ignored;
    _score(kScores[choice]);
    return KeyEventResult.handled;
  }

  /// Downloads the recordings of this and all following sentences.
  Future<void> _downloadAudio() async {
    final l10n = AppLocalizations.of(context);
    final items = _sentences.sublist(_index);
    setState(() => _downloading = true);
    for (final item in items) {
      final paths = [
        _text(item, 'sentence_audio_path'),
        for (final qa in _qaOf(item)) ...[
          _text(qa, 'question_audio_path'),
          _text(qa, 'answer_audio_path'),
        ],
      ];
      for (final path in paths.where((p) => p.isNotEmpty)) {
        await SyncService.ensureLocalAndGetUri(path);
      }
      if (!mounted) return;
    }
    setState(() => _downloading = false);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.syncedAudioCount(items.length))));
  }

  // ── UI ──────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          leading: homeButton(context),
          title: Text(_translating
              ? l10n.translationExerciseTitle
              : l10n.sentenceReviewTitle),
          actions: [
            const OfflineBadge(),
            if (_sentences.isNotEmpty)
              Text('${_index + 1}/${_sentences.length}',
                  style: Theme.of(context).textTheme.bodySmall),
            PopupMenuButton<VoidCallback>(
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: () => context.push('/stats'),
                  child: Text(l10n.statsTitle),
                ),
                if (!kIsWeb && _sentences.isNotEmpty)
                  PopupMenuItem(
                    value: _downloadAudio,
                    enabled: !_downloading,
                    child: Text(l10n.downloadReviewAudio),
                  ),
                const PopupMenuDivider(),
                ...textSizeMenuItems(context),
              ],
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: LinearProgressIndicator(
              minHeight: 3,
              value: _loading || _downloading
                  ? null
                  : (_sentences.isEmpty ? 0 : _index / _sentences.length),
            ),
          ),
        ),
        body: Focus(
          focusNode: _pageFocus,
          onKeyEvent: _onKey,
          child: ContentWidth(child: _buildBody(l10n)),
        ),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_sentences.isEmpty) {
      return EmptyState(
        icon: _unreachable ? Icons.cloud_off : Icons.check_circle_outline,
        title: _unreachable ? null : l10n.allCaughtUp,
        message:
            _unreachable ? l10n.offlineLoadNewSentences : l10n.noSentencesDue,
        action: FilledButton.tonal(
          onPressed: _load,
          child: Text(_unreachable ? l10n.retryButton : l10n.refreshButton),
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: ListenableBuilder(
            listenable: _clips,
            // Not a lazy list: it would drop attempts that scroll out of view.
            builder: (context, _) => SingleChildScrollView(
              key: ValueKey(_index), // a new card starts at the top
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_unreachable) ...[
                    Notice(l10n.offlineShowingCached, warning: true),
                    const SizedBox(height: 12),
                  ],
                  _buildSource(l10n),
                  const SizedBox(height: 12),
                  _buildCard(l10n),
                  if (_qaOf(_item).isNotEmpty && (_revealed || _translating))
                    _buildQa(l10n),
                ],
              ),
            ),
          ),
        ),
        _buildBottomBar(l10n),
      ],
    );
  }

  /// Which day the sentence is from, and how well it is known.
  Widget _buildSource(AppLocalizations l10n) {
    final title = _text(_item, 'title');
    final status = (_item['reviewing'] as Map<String, dynamic>?)?['status'];
    return Text(
      [
        formatDay(context, _text(_item, 'date')),
        if (title.isNotEmpty) title,
        l10n.reviewStatus(status as String? ?? 'new'),
      ].join('  ·  '),
      style: Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }

  Widget _buildCard(AppLocalizations l10n) {
    final colors = AppColors.of(context);
    final scale = AppSettings.instance.textScale;
    final original = _text(_item, 'input_language_sentence');
    final study = _text(_item, 'sentence').isEmpty
        ? _text(_item, 'output_language_translation')
        : _text(_item, 'sentence');
    final plain = _text(_item, 'output_language_translation');
    final tips = _text(_item, 'tips');
    final attempt = _attempt.text.trim();

    final studyText = Text(study,
        style: TextStyle(
            fontSize: 20 * scale,
            fontWeight: FontWeight.w500,
            color: colors.sentence));
    final originalText = Text(original,
        style: TextStyle(
            fontSize: (_translating ? 20 : 17) * scale,
            fontWeight: _translating ? FontWeight.w500 : null,
            color: colors.translation));
    final studyRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: studyText),
        _playButton(
            (key: _sentenceClip, path: _text(_item, 'sentence_audio_path')),
            size: 32),
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _translating ? originalText : studyRow,
            if (_translating && !_revealed) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _attempt,
                focusNode: _attemptFocus,
                decoration: InputDecoration(
                  labelText: l10n.translationAttemptLabel,
                  border: const OutlineInputBorder(),
                ),
                style: TextStyle(fontSize: 16 * scale),
                textInputAction: TextInputAction.done,
                onChanged: (_) => _started = true,
                onSubmitted: (_) => _reveal(),
              ),
            ],
            if (_revealed) ...[
              const Divider(height: 28),
              _translating ? studyRow : originalText,
              if (_translating && attempt.isNotEmpty) ...[
                const SizedBox(height: 12),
                AnswerDiff(
                    attempt: attempt, answer: study, fontSize: 16 * scale),
              ],
              if (plain.isNotEmpty && plain != study) ...[
                const SizedBox(height: 8),
                Text(plain, style: TextStyle(fontSize: 15 * scale)),
              ],
              if (tips.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('💡 $tips',
                    style: TextStyle(fontSize: 14 * scale, color: colors.tip)),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQa(AppLocalizations l10n) {
    final qa = _qaOf(_item);
    final clips = <Clip>[
      for (final (i, pair) in qa.indexed) ...[
        (key: 'q$i', path: _text(pair, 'question_audio_path')),
        (key: 'a$i', path: _text(pair, 'answer_audio_path')),
      ],
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: () => setState(() => _showQa = !_showQa),
                icon: Icon(_showQa ? Icons.expand_less : Icons.expand_more),
                label: Text(_showQa ? l10n.hideQa : l10n.showQa(qa.length)),
              ),
              const Spacer(),
              if (_showQa && !_translating)
                TextButton.icon(
                  onPressed: () =>
                      _clips.isSequence ? _clips.stop() : _clips.play(clips),
                  icon: Icon(
                      _clips.isSequence ? Icons.stop : Icons.play_arrow),
                  label: Text(_clips.isSequence
                      ? l10n.stopButton
                      : l10n.playAllButton),
                ),
            ],
          ),
          if (_showQa)
            for (final (i, pair) in qa.indexed)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _QaLine(
                        key: ValueKey('$_index/q$i'),
                        study: _text(pair, 'question'),
                        translation: _text(pair, 'question_input'),
                        color: AppColors.of(context).question,
                        exercise: _translating,
                        playButton: _playButton(clips[2 * i]),
                      ),
                      const SizedBox(height: 10),
                      _QaLine(
                        key: ValueKey('$_index/a$i'),
                        study: _text(pair, 'answer'),
                        translation: _text(pair, 'answer_input'),
                        color: AppColors.of(context).answer,
                        exercise: _translating,
                        playButton: _playButton(clips[2 * i + 1]),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _playButton(Clip clip, {double size = 24}) {
    if (clip.path.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final active = _clips.activeKey == clip.key;
    final failed = _clips.failedKey == clip.key;
    return IconButton(
      tooltip: failed
          ? l10n.audioUnavailable
          : active
              ? l10n.stopButton
              : l10n.playButton,
      iconSize: size,
      color: Theme.of(context).colorScheme.primary,
      onPressed: () => _clips.toggle(clip),
      icon: active && _clips.loading
          ? SizedBox(
              width: size,
              height: size,
              child: const CircularProgressIndicator(strokeWidth: 2))
          : failed
              ? Icon(Icons.volume_off_outlined,
                  color: AppColors.of(context).warning)
              : Icon(active
                  ? Icons.stop_circle_outlined
                  : Icons.play_circle_outline),
    );
  }

  Widget _buildBottomBar(AppLocalizations l10n) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_revealed) ...[
              Text(l10n.howWellDidYouRemember,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              ScoreBar(
                onScore: _score,
                intervals: _item['next_intervals'] as Map<String, dynamic>?,
              ),
            ] else
              FilledButton(
                onPressed: _reveal,
                style:
                    FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                child: Text(l10n.showAnswer),
              ),
            TextButton(onPressed: _next, child: Text(l10n.skipButton)),
          ],
        ),
      ),
    );
  }
}

/// A question or an answer.  As an [exercise] it shows the translation and
/// lets the user write the study language before looking at it.
class _QaLine extends StatefulWidget {
  final String study;
  final String translation;
  final Color color;
  final bool exercise;
  final Widget playButton;

  const _QaLine({
    super.key,
    required this.study,
    required this.translation,
    required this.color,
    required this.exercise,
    required this.playButton,
  });

  @override
  State<_QaLine> createState() => _QaLineState();
}

class _QaLineState extends State<_QaLine> {
  final _attempt = TextEditingController();
  bool _revealed = false;

  @override
  void dispose() {
    _attempt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = AppSettings.instance.textScale;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final study = Text(widget.study,
        style: TextStyle(fontSize: 16 * scale, color: widget.color));

    if (!widget.exercise || widget.translation.isEmpty) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                study,
                if (widget.translation.isNotEmpty)
                  Text(widget.translation,
                      style: TextStyle(fontSize: 14 * scale, color: muted)),
              ],
            ),
          ),
          widget.playButton,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.translation,
            style: TextStyle(fontSize: 16 * scale, color: widget.color)),
        const SizedBox(height: 6),
        if (!_revealed)
          TextField(
            controller: _attempt,
            decoration: InputDecoration(
              hintText: l10n.translationAttemptLabel,
              border: const OutlineInputBorder(),
              isDense: true,
              suffixIcon: IconButton(
                tooltip: l10n.showAnswer,
                icon: const Icon(Icons.visibility_outlined),
                onPressed: () => setState(() => _revealed = true),
              ),
            ),
            style: TextStyle(fontSize: 15 * scale),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => setState(() => _revealed = true),
          )
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Expanded(child: study), widget.playButton],
          ),
          if (_attempt.text.trim().isNotEmpty)
            AnswerDiff(
                attempt: _attempt.text.trim(),
                answer: widget.study,
                fontSize: 15 * scale),
        ],
      ],
    );
  }
}
