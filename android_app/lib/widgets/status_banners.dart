import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/generation_manager.dart';
import '../services/sync_manager.dart';
import '../theme.dart';

/// Progress of lesson downloads, and the result for a few seconds.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: SyncManager.instance,
        builder: (context, _) {
          final sync = SyncManager.instance;
          final l10n = AppLocalizations.of(context);
          final text = switch (sync.phase) {
            SyncPhase.idle => null,
            SyncPhase.preparing => l10n.syncPreparing,
            SyncPhase.downloading => l10n.syncDownloading(
                sync.current, sync.total),
            SyncPhase.cachingText => l10n.syncCachingText,
            SyncPhase.done => l10n.syncedFiles(sync.current),
            SyncPhase.cancelled => l10n.syncCancelled,
            SyncPhase.failed => l10n.syncFailed(sync.error),
          };
          if (text == null) return const SizedBox.shrink();
          return _Banner(
            text: text,
            busy: sync.isSyncing,
            progress: sync.progress,
            problem: sync.phase == SyncPhase.failed,
            action: sync.isSyncing
                ? TextButton(
                    onPressed: sync.cancel, child: Text(l10n.cancelButton))
                : _CloseButton(sync.dismiss),
          );
        },
      );
}

/// Progress and result of lesson creation on the server.
class GenerationBanner extends StatelessWidget {
  const GenerationBanner({super.key});

  void _showLog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.generationDetails),
        content: SizedBox(
          width: 560,
          child: ListenableBuilder(
            listenable: GenerationManager.instance,
            builder: (_, __) => SingleChildScrollView(
              reverse: true,
              child: SelectableText(
                GenerationManager.instance.log.isEmpty
                    ? '…'
                    : GenerationManager.instance.log,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.closeButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: GenerationManager.instance,
        builder: (context, _) {
          final generation = GenerationManager.instance;
          final l10n = AppLocalizations.of(context);
          final text = switch (generation.phase) {
            GenerationPhase.idle => null,
            GenerationPhase.running => l10n.generationRunning,
            GenerationPhase.done => l10n.generationDone,
            GenerationPhase.failed => l10n.generationFailed,
            GenerationPhase.unavailable => generation.error.isEmpty
                ? l10n.generationUnavailable
                : '${l10n.generationUnavailable} ${generation.error}',
          };
          if (text == null) return const SizedBox.shrink();
          return _Banner(
            text: text,
            busy: generation.isRunning,
            problem: generation.phase == GenerationPhase.failed ||
                generation.phase == GenerationPhase.unavailable,
            action: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (generation.isRunning ||
                    generation.phase == GenerationPhase.failed)
                  TextButton(
                    onPressed: () => _showLog(context),
                    child: Text(l10n.generationDetails),
                  ),
                if (!generation.isRunning) _CloseButton(generation.dismiss),
              ],
            ),
          );
        },
      );
}

class _CloseButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _CloseButton(this.onPressed);

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: AppLocalizations.of(context).closeButton,
        icon: const Icon(Icons.close, size: 18),
        onPressed: onPressed,
      );
}

class _Banner extends StatelessWidget {
  final String text;
  final bool busy;
  final bool problem;
  final double? progress;
  final Widget action;

  const _Banner({
    required this.text,
    required this.busy,
    required this.action,
    this.problem = false,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    return Material(
      color: problem ? colors.warningContainer : scheme.secondaryContainer,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) LinearProgressIndicator(value: progress, minHeight: 3),
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: problem
                          ? colors.warning
                          : scheme.onSecondaryContainer,
                    ),
                  ),
                ),
                action,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
