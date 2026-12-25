import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingodiary_app/l10n/app_localizations.dart';

void main() {
  test('every text exists in every language', () {
    final english = AppLocalizations.keysOf('en');
    for (final locale in AppLocalizations.supportedLocales) {
      expect(AppLocalizations.keysOf(locale.languageCode), english,
          reason: locale.languageCode);
    }
  });

  test('counts use the right form', () {
    expect(const AppLocalizations(Locale('en')).sentenceCount(1), '1 sentence');
    expect(
        const AppLocalizations(Locale('en')).sentenceCount(0), '0 sentences');
  });
}
