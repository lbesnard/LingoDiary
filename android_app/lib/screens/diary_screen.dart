import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/diary_draft.dart';
import '../services/generation_manager.dart';
import '../services/local_db_service.dart';
import '../services/sync_manager.dart';
import '../utils/lesson_info.dart';
import '../widgets/app_page.dart';
import 'translation_attempt_screen.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  DateTime _date = DateTime.now();
  final List<String> _sentences = [];
  final _input = TextEditingController();
  final _inputFocus = FocusNode();

  // Index of the sentence being edited in place (-1 = none)
  int _editingIndex = -1;
  final _editController = TextEditingController();

  bool _saving = false;

  /// What became of the last entry that was saved.
  String? _message;
  bool _messageIsWarning = false;
  ({String date, List<String> sentences})? _saved;

  /// Past days, newest first.  Null until the server has sent them.
  List<Map<String, dynamic>>? _days;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
    _loadDays();
    GenerationManager.instance.addListener(_onGenerationChanged);
  }

  @override
  void dispose() {
    GenerationManager.instance.removeListener(_onGenerationChanged);
    _input.dispose();
    _inputFocus.dispose();
    _editController.dispose();
    super.dispose();
  }

  void _onGenerationChanged() {
    if (GenerationManager.instance.phase == GenerationPhase.done) _loadDays();
  }

  Future<void> _loadDays() async {
    try {
      final days = await ApiService.getDiaryDays();
      if (mounted) setState(() => _days = days);
    } catch (_) {
      // Offline, or an older server: the page works without the list.
    }
  }

  // ── Draft ───────────────────────────────────────────────────────────────────

  Future<void> _restoreDraft() async {
    final draft = await DiaryDraft.load();
    if (draft == null || !mounted) return;
    setState(() {
      _date = draft.date;
      _sentences.insertAll(0, draft.sentences);
      if (_input.text.isEmpty) _input.text = draft.typing;
    });
  }

  void _saveDraft() => unawaited(DiaryDraft(
          date: _date, sentences: List.of(_sentences), typing: _input.text)
      .save());

  void _changeDraft(VoidCallback change) {
    setState(change);
    _saveDraft();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) _changeDraft(() => _date = picked);
  }

  /// Moves the text in the input field to the list.
  void _addSentence() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    _changeDraft(() {
      _sentences.add(text);
      _message = null;
      _saved = null;
    });
  }

  void _removeSentence(int index) => _changeDraft(() {
        _sentences.removeAt(index);
        _editingIndex = -1;
      });

  void _startEditing(int index) {
    _commitEdit();
    _editController.text = _sentences[index];
    setState(() => _editingIndex = index);
  }

  /// An empty text leaves the sentence as it was.
  void _commitEdit() {
    if (_editingIndex < 0) return;
    final text = _editController.text.trim();
    _changeDraft(() {
      if (text.isNotEmpty) _sentences[_editingIndex] = text;
      _editingIndex = -1;
    });
  }

  // ── Save ────────────────────────────────────────────────────────────────────

  /// Sends an entry, or puts it in the outbox if the server can't be reached.
  /// Returns whether it was sent; throws if the server refused it.
  //
  // Not part of _saveEntry on purpose: with a flag set inside its try block,
  // dart2js (Flutter 3.44) mixed that flag up with the list of sentences.
  Future<bool> _send(String date, List<String> sentences) async {
    try {
      await ApiService.addSentences(date, sentences);
      return true;
    } catch (e) {
      final sessionEnded = e is ApiException && e.statusCode == 401;
      if (sessionEnded || !SyncManager.canRetry(e)) rethrow;
    }
    await LocalDbService.queueDiaryEntry(date, sentences);
    return false;
  }

  Future<void> _saveEntry() async {
    final l10n = AppLocalizations.of(context);
    _commitEdit();
    _addSentence();
    if (_sentences.isEmpty) {
      _inputFocus.requestFocus();
      setState(() {
        _message = l10n.diaryAddSentenceFirst;
        _messageIsWarning = true;
      });
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
      _saved = null;
    });

    final date = dateKey(_date);
    final sentences = List.of(_sentences);
    final bool sent;
    try {
      sent = await _send(date, sentences);
    } catch (e) {
      // The entry stays on the page, and in the draft.
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message =
            l10n.diaryNotSaved(e is ApiException ? e.message : e.toString());
        _messageIsWarning = true;
      });
      return;
    }

    await DiaryDraft(date: _date).save(); // empty: removes the draft
    if (sent) unawaited(GenerationManager.instance.start());
    if (!mounted) return;
    setState(() {
      _saving = false;
      _sentences.clear();
      _date = DateTime.now();
      _message = sent
          ? l10n.diaryEntrySaved(sentences.length)
          : l10n.diarySavedOffline;
      _messageIsWarning = false;
      _saved = (date: date, sentences: sentences);
    });
    _loadDays();
  }

  Future<void> _translateNow() async {
    final saved = _saved!;
    // Above the navigation bar: changing tabs would drop what was typed.
    final done = await Navigator.of(context, rootNavigator: true)
        .push<bool>(MaterialPageRoute(
      builder: (_) => TranslationAttemptScreen(
          date: saved.date, sentences: saved.sentences),
    ));
    if (done == true && mounted) setState(() => _saved = null);
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final days = _days ?? const [];
    return TabPage(
      title: l10n.navDiary,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: _buildEditor(l10n)),
          ),
          if (days.isNotEmpty) ...[
            SliverToBoxAdapter(child: _buildDaysHeader(l10n, days)),
            SliverList.builder(
              itemCount: days.length,
              itemBuilder: (_, i) => _buildDayTile(l10n, days[i]),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ],
      ),
    );
  }

  Widget _buildEditor(AppLocalizations l10n) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(l10n.diaryNewEntry,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(DateUtils.isSameDay(_date, DateTime.now())
                  ? l10n.today
                  : formatDay(context, dateKey(_date))),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _sentences.length; i++)
          i == _editingIndex ? _buildEditRow(l10n) : _buildSentence(l10n, i),
        TextField(
          // Without a key, a sentence added above would replace the field and
          // take the focus away.
          key: const ValueKey('input'),
          controller: _input,
          focusNode: _inputFocus,
          decoration: InputDecoration(
            hintText: l10n.diaryTypeSentenceHint,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: l10n.addButton,
              icon: const Icon(Icons.add),
              onPressed: () {
                _addSentence();
                _inputFocus.requestFocus();
              },
            ),
          ),
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onChanged: (_) => _saveDraft(),
          // Unlike onSubmitted, this keeps the focus: the user can write on.
          onEditingComplete: _addSentence,
        ),
        if (_sentences.isEmpty) ...[
          const SizedBox(height: 6),
          Text(l10n.diaryHint, style: TextStyle(fontSize: 13, color: muted)),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _saving ? null : _saveEntry,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          icon: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.auto_awesome),
          label: Text(l10n.diarySaveAndCreate),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Notice(_message!, warning: _messageIsWarning),
        ],
        if (_saved != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _translateNow,
            icon: const Icon(Icons.translate),
            label: Text(l10n.translateNowButton),
          ),
        ],
      ],
    );
  }

  Widget _buildSentence(AppLocalizations l10n, int i) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text('${i + 1}.', style: TextStyle(color: muted)),
          const SizedBox(width: 8),
          Expanded(child: Text(_sentences[i])),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            tooltip: l10n.editTooltip,
            onPressed: () => _startEditing(i),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            tooltip: l10n.removeTooltip,
            onPressed: () => _removeSentence(i),
          ),
        ],
      ),
    );
  }

  Widget _buildEditRow(AppLocalizations l10n) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _editController,
                autofocus: true,
                decoration: const InputDecoration(
                    border: OutlineInputBorder(), isDense: true),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _commitEdit(),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: l10n.confirmTooltip,
              onPressed: _commitEdit,
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: l10n.cancelButton,
              onPressed: () => setState(() => _editingIndex = -1),
            ),
          ],
        ),
      );

  Widget _buildDaysHeader(
      AppLocalizations l10n, List<Map<String, dynamic>> days) {
    final missing = days.any((day) => day['has_lesson'] != true);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(l10n.diaryPastDays,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          if (missing)
            ListenableBuilder(
              listenable: GenerationManager.instance,
              builder: (_, __) => TextButton(
                onPressed: GenerationManager.instance.isRunning
                    ? null
                    : GenerationManager.instance.start,
                child: Text(l10n.diaryCreateMissing),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDayTile(AppLocalizations l10n, Map<String, dynamic> day) {
    final date = day['date'] as String;
    final title = day['title'] as String? ?? '';
    final label = formatDay(context, date);
    final count = l10n.sentenceCount(day['entry_count'] as int? ?? 0);
    final hasLesson = day['has_lesson'] == true;
    return ListTile(
      title: Text(title.isEmpty ? label : title),
      subtitle: Text([
        if (title.isNotEmpty) label,
        count,
        if (!hasLesson) l10n.noLessonYet,
      ].join('  ·  ')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/diary/day/$date'),
    );
  }
}
