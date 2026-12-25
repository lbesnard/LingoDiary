import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../widgets/app_page.dart';

/// The two ways to review, and the statistics.
class ReviewMenuScreen extends StatelessWidget {
  const ReviewMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabPage(
      title: l10n.navReview,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _choice(context, Icons.hearing, l10n.sentenceReviewTitle,
              l10n.sentenceReviewSubtitle, '/review/sentences'),
          const SizedBox(height: 12),
          _choice(context, Icons.translate, l10n.translationExerciseTitle,
              l10n.translationExerciseSubtitle, '/review/translation'),
          const SizedBox(height: 12),
          _choice(context, Icons.bar_chart, l10n.statsTitle,
              l10n.statsSubtitle, '/stats'),
        ],
      ),
    );
  }

  Widget _choice(BuildContext context, IconData icon, String title,
          String subtitle, String path) =>
      Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading:
              Icon(icon, color: Theme.of(context).colorScheme.primary),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(path),
        ),
      );
}
