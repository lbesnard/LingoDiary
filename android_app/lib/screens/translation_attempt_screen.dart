import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/local_db_service.dart';
import '../services/sync_manager.dart';
import '../widgets/app_page.dart';

/// Lets the user translate a new entry before seeing the lesson.
/// Pops with true once the attempts have been saved.
class TranslationAttemptScreen extends StatefulWidget {
  final String date;
  final List<String> sentences;

  const TranslationAttemptScreen({
    super.key,
    required this.date,
    required this.sentences,
  });

  @override
  State<TranslationAttemptScreen> createState() =>
      _TranslationAttemptScreenState();
}

class _TranslationAttemptScreenState extends State<TranslationAttemptScreen> {
  late final List<TextEditingController> _controllers = [
    for (final _ in widget.sentences) TextEditingController()
  ];
  bool _saving = false;

  /// Whether there is something to save, or to lose.
  bool get _hasText => _controllers.any((c) => c.text.trim().isNotEmpty);

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);

    final written = [
      for (var i = 0; i < _controllers.length; i++)
        if (_controllers[i].text.trim().isNotEmpty) i
    ];
    await LocalDbService.savePendingTrials(
      widget.date,
      [for (final i in written) widget.sentences[i]],
      [for (final i in written) _controllers[i].text.trim()],
    );
    final sync = SyncManager.instance;
    if (sync.isOnline) await sync.flushPending();
    final waiting = (await LocalDbService.getUnsyncedTrials()).isNotEmpty;

    messenger.showSnackBar(SnackBar(
        content: Text(waiting
            ? l10n.translationAttemptSavedLocally
            : l10n.translationAttemptSaved)));
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(l10n.discardAttemptsQuestion),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancelButton)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.discardButton)),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope<bool>(
      canPop: _saving || !_hasText,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.translationAttemptTitle)),
        body: ContentWidth(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < widget.sentences.length; i++) ...[
                        Text('${i + 1}. ${widget.sentences[i]}',
                            style: Theme.of(context).textTheme.bodyLarge),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _controllers[i],
                          autofocus: i == 0,
                          decoration: InputDecoration(
                            hintText: l10n.translationAttemptLabel,
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                          textInputAction: i < widget.sentences.length - 1
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _saving || !_hasText ? null : _save,
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48)),
                  child: Text(l10n.saveAttemptsButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
