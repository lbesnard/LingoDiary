import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/sync_manager.dart';
import '../theme.dart';

/// SM-2 scores: again, hard, good, easy.
const kScores = [0, 2, 3, 5];

/// The four score buttons, each with the days until the next review if known.
class ScoreBar extends StatelessWidget {
  /// Null disables the buttons.
  final ValueChanged<int>? onScore;

  /// Days by score, with the score as text, as the server sends it.
  final Map<String, dynamic>? intervals;

  const ScoreBar({super.key, required this.onScore, this.intervals});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    return Row(
      children: [
        for (final score in kScores)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: OutlinedButton(
                onPressed: onScore == null ? null : () => onScore!(score),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.score(score),
                  side: BorderSide(
                      color: onScore == null
                          ? Theme.of(context).colorScheme.outlineVariant
                          : colors.score(score).withValues(alpha: 0.6)),
                  padding:
                      const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.scoreLabel(score),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (intervals?['$score'] is int)
                      Text(
                        l10n.intervalDays(intervals!['$score'] as int),
                        style: const TextStyle(fontSize: 11),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Tells the user what became of a score, unless it simply arrived.
/// Returns whether there was something to tell.
bool showScoreProblem(BuildContext context, ScoreOutcome outcome) {
  final l10n = AppLocalizations.of(context);
  final text = switch (outcome.status) {
    ScoreStatus.sent => null,
    ScoreStatus.queued => l10n.scoreSavedWillSync,
    ScoreStatus.rejected => l10n.scoreRejected,
  };
  if (text == null) return false;
  ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
  return true;
}
