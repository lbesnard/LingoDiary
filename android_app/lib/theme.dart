import 'package:flutter/material.dart';

/// Colors with a meaning in LingoDiary, for the light and the dark theme.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Text in the study language.
  final Color sentence;
  final Color question;
  final Color answer;

  /// Text in the diary's language.
  final Color translation;
  final Color tip;
  final Color success;
  final Color warning;
  final Color warningContainer;
  final Color scoreAgain;
  final Color scoreHard;
  final Color scoreGood;
  final Color scoreEasy;

  const AppColors({
    required this.sentence,
    required this.question,
    required this.answer,
    required this.translation,
    required this.tip,
    required this.success,
    required this.warning,
    required this.warningContainer,
    required this.scoreAgain,
    required this.scoreHard,
    required this.scoreGood,
    required this.scoreEasy,
  });

  static const light = AppColors(
    sentence: Color(0xFF3949AB),
    question: Color(0xFFBF360C),
    answer: Color(0xFF2E7D32),
    translation: Color(0xFF00695C),
    tip: Color(0xFF8D5A00),
    success: Color(0xFF2E7D32),
    warning: Color(0xFF8A4B00),
    warningContainer: Color(0xFFFFEFD9),
    scoreAgain: Color(0xFFC62828),
    scoreHard: Color(0xFFB45309),
    scoreGood: Color(0xFF1565C0),
    scoreEasy: Color(0xFF2E7D32),
  );

  static const dark = AppColors(
    sentence: Color(0xFFB7C0FF),
    question: Color(0xFFFFB38A),
    answer: Color(0xFF9BD8A0),
    translation: Color(0xFF80CBC4),
    tip: Color(0xFFFFD180),
    success: Color(0xFF9BD8A0),
    warning: Color(0xFFFFCC90),
    warningContainer: Color(0xFF4A3110),
    scoreAgain: Color(0xFFFF9E94),
    scoreHard: Color(0xFFFFBE7A),
    scoreGood: Color(0xFF9CC9FF),
    scoreEasy: Color(0xFF9BD8A0),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  /// Color of an SM-2 score (0, 2, 3 or 5).
  Color score(int score) => switch (score) {
        0 => scoreAgain,
        2 => scoreHard,
        3 => scoreGood,
        _ => scoreEasy,
      };

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      sentence: mix(sentence, other.sentence),
      question: mix(question, other.question),
      answer: mix(answer, other.answer),
      translation: mix(translation, other.translation),
      tip: mix(tip, other.tip),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      warningContainer: mix(warningContainer, other.warningContainer),
      scoreAgain: mix(scoreAgain, other.scoreAgain),
      scoreHard: mix(scoreHard, other.scoreHard),
      scoreGood: mix(scoreGood, other.scoreGood),
      scoreEasy: mix(scoreEasy, other.scoreEasy),
    );
  }
}

ThemeData buildTheme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo, brightness: brightness),
      extensions: [
        brightness == Brightness.dark ? AppColors.dark : AppColors.light,
      ],
    );
