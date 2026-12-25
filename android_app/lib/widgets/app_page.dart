import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../services/sync_manager.dart';
import '../theme.dart';

/// Widest that reading content gets, on tablets and in a browser.
const double kContentWidth = 720;

/// The frame of one of the four main pages: a title bar with the app-wide
/// actions, and its content.
class TabPage extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final Widget body;

  const TabPage({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
  });

  void _showHelp(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.helpTitle),
        content: SingleChildScrollView(child: Text(l10n.helpBody)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.helpClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          const OfflineBadge(),
          ...actions,
          IconButton(
            tooltip: l10n.helpTooltip,
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
          IconButton(
            tooltip: l10n.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ContentWidth(child: body),
    );
  }
}

/// Centers [child] and keeps its lines at a readable length.
class ContentWidth extends StatelessWidget {
  final Widget child;
  const ContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kContentWidth),
          child: child,
        ),
      );
}

/// A way home for full-screen pages that were opened directly by their URL.
/// Null when there is a page to go back to: the app bar has its own button.
Widget? homeButton(BuildContext context) => context.canPop()
    ? null
    : IconButton(
        tooltip: AppLocalizations.of(context).navHome,
        icon: const Icon(Icons.home_outlined),
        onPressed: () => context.go('/'),
      );

/// Shown only while the server can't be reached.
class OfflineBadge extends StatelessWidget {
  const OfflineBadge({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: SyncManager.instance,
        builder: (context, _) {
          final sync = SyncManager.instance;
          if (sync.isOnline || !sync.connectionChecked) {
            return const SizedBox.shrink();
          }
          return Tooltip(
            message: AppLocalizations.of(context).serverOffline,
            triggerMode: TooltipTriggerMode.tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child:
                  Icon(Icons.cloud_off, color: AppColors.of(context).warning),
            ),
          );
        },
      );
}

/// Centered icon and text for a page that has nothing to list.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            if (title != null) ...[
              Text(title!,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// A tinted line of text for a result or a problem.
class Notice extends StatelessWidget {
  final String text;
  final bool warning;
  const Notice(this.text, {super.key, this.warning = false});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color:
            warning ? colors.warningContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(warning ? Icons.warning_amber : Icons.check_circle_outline,
              size: 20, color: warning ? colors.warning : colors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: warning ? colors.warning : scheme.onSurface)),
          ),
        ],
      ),
    );
  }
}
