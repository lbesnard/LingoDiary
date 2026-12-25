import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../utils/word_diff.dart';

/// What the user wrote, with the words that differ from the answer marked.
class AnswerDiff extends StatelessWidget {
  final String attempt;
  final String answer;
  final double fontSize;

  const AnswerDiff({
    super.key,
    required this.attempt,
    required this.answer,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final words = diffWords(attempt, answer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppLocalizations.of(context).translationAttemptLabel,
            style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(children: [
            for (final (i, w) in words.indexed) ...[
              if (i > 0) const TextSpan(text: ' '),
              TextSpan(
                text: w.word,
                // Underlined too, so that it does not depend on color alone.
                style: w.matches
                    ? TextStyle(color: colors.success)
                    : TextStyle(
                        color: colors.scoreAgain,
                        decoration: TextDecoration.underline,
                        decorationColor: colors.scoreAgain,
                      ),
              ),
            ],
          ]),
          style: TextStyle(fontSize: fontSize),
        ),
      ],
    );
  }
}
