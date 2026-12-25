import 'package:flutter/material.dart';

/// `2026-05-01`, the form the server uses for a day.
String dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// The day in the reader's own format, or the text itself if it is no date.
String formatDay(BuildContext context, String? date) {
  final parsed = DateTime.tryParse((date ?? '').replaceAll('/', '-'));
  if (parsed == null) return date ?? '';
  return MaterialLocalizations.of(context).formatShortDate(parsed);
}

final _datePattern = RegExp(r'\d{4}-\d{2}-\d{2}');

/// The day a lesson belongs to, from the server or from its file name.
String? lessonDate(Map<String, dynamic> lesson) =>
    lesson['date'] as String? ??
    _datePattern.firstMatch(lesson['base'] as String? ?? '')?.group(0) ??
    _datePattern.firstMatch(lesson['display'] as String? ?? '')?.group(0);

/// A lesson's title without the date the server puts in front of it.
/// Empty when the lesson has no title.
String lessonTitle(Map<String, dynamic> lesson) =>
    (lesson['display'] as String? ?? '')
        .replaceFirst(RegExp(r'^\d{4}-\d{2}-\d{2}[\s_-]*'), '')
        .trim();
