import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/lesson_info.dart';
import 'auth_service.dart';

/// The diary entry being written, kept on the device until it is saved.
class DiaryDraft {
  final DateTime date;
  final List<String> sentences;

  /// Text still in the input field.
  final String typing;

  const DiaryDraft({
    required this.date,
    this.sentences = const [],
    this.typing = '',
  });

  bool get isEmpty => sentences.isEmpty && typing.trim().isEmpty;

  /// Each account has its own draft: people can share a browser.
  static Future<String> _key() async =>
      'diary_draft_${await AuthService.getUsername() ?? ''}';

  static Future<DiaryDraft?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(await _key());
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return DiaryDraft(
        date: DateTime.parse(data['date'] as String),
        sentences: (data['sentences'] as List).cast<String>(),
        typing: data['typing'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final key = await _key();
    if (isEmpty) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(
      key,
      jsonEncode({
        'date': dateKey(date),
        'sentences': sentences,
        'typing': typing,
      }),
    );
  }
}
