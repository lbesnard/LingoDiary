import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/lesson_finder.dart';
import '../services/local_db_service.dart';
import '../theme.dart';
import '../utils/lesson_info.dart';
import '../widgets/answer_diff.dart';
import '../widgets/app_page.dart';

/// One past day of the diary: what was written, and its translation.
class DayScreen extends StatefulWidget {
  /// YYYY-MM-DD
  final String date;
  const DayScreen({super.key, required this.date});

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  Map<String, dynamic>? _day;
  Map<String, dynamic>? _lesson;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    Map<String, dynamic>? day;
    try {
      day = await ApiService.getDayData(widget.date);
      await LocalDbService.saveDayCache(widget.date, day);
    } catch (_) {
      day ??= await LocalDbService.getDayCache(widget.date);
    }
    final lesson = await findLesson(widget.date);
    if (!mounted) return;
    setState(() {
      _day = day;
      _lesson = lesson;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: homeButton(context),
        title: Text(formatDay(context, widget.date)),
      ),
      body: ContentWidth(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _day == null
                ? EmptyState(
                    icon: Icons.cloud_off,
                    message: l10n.dayNotAvailable,
                    action: FilledButton.tonal(
                        onPressed: _load, child: Text(l10n.retryButton)),
                  )
                : _buildDay(l10n, _day!),
      ),
    );
  }

  Widget _buildDay(AppLocalizations l10n, Map<String, dynamic> day) {
    final theme = Theme.of(context);
    final title = day['title'] as String? ?? '';
    final entries =
        (day['entries'] as List? ?? []).cast<Map<String, dynamic>>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (title.isNotEmpty) ...[
          Text(title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
        ],
        if (_lesson != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: () =>
                  context.push('/lessons/player', extra: _lesson),
              icon: const Icon(Icons.headphones),
              label: Text(l10n.listenToLesson),
            ),
          )
        else
          Text(l10n.noLessonYet,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 16),
        for (final entry in entries) _buildEntry(entry),
      ],
    );
  }

  Widget _buildEntry(Map<String, dynamic> entry) {
    final original = entry['input_language_sentence'] as String? ?? '';
    final translation = entry['output_language_translation'] as String? ?? '';
    final attempt = entry['user_trial_translation'] as String? ?? '';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(original, style: const TextStyle(fontSize: 15)),
            if (translation.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(translation,
                  style: TextStyle(
                      fontSize: 15, color: AppColors.of(context).sentence)),
            ],
            if (attempt.isNotEmpty) ...[
              const SizedBox(height: 8),
              // Nothing to compare with until the lesson exists.
              if (translation.isEmpty)
                Text(attempt,
                    style: const TextStyle(fontStyle: FontStyle.italic))
              else
                AnswerDiff(
                    attempt: attempt, answer: translation, fontSize: 15),
            ],
          ],
        ),
      ),
    );
  }
}
