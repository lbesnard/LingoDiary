import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lingodiary_app/l10n/app_localizations.dart';
import 'package:lingodiary_app/screens/review_screen.dart';
import 'package:lingodiary_app/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shows the screen offline, with one sentence on the device.
Future<void> _open(WidgetTester tester, ReviewMode mode,
    {Locale locale = const Locale('en')}) async {
  SharedPreferences.setMockInitialValues({
    'sentences_due_cache': jsonEncode([
      {
        'date': '2026/05/01',
        'entry_index': 1,
        'sentence': 'Jeg spiser et eple.',
        'input_language_sentence': 'Je mange une pomme.',
        'qa': [],
        'next_intervals': {'0': 1, '2': 1, '3': 3, '5': 7},
      }
    ]),
  });
  await tester.pumpWidget(MaterialApp.router(
    theme: buildTheme(Brightness.dark),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    routerConfig: GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => ReviewScreen(mode: mode)),
    ]),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('scores appear with the answer, not before', (tester) async {
    await _open(tester, ReviewMode.sentences);
    expect(find.text('Jeg spiser et eple.'), findsOneWidget);
    expect(find.text('Je mange une pomme.'), findsNothing);
    expect(find.text('Good'), findsNothing);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('Je mange une pomme.'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('3 d'), findsOneWidget);
  });

  testWidgets('the translation exercise compares the attempt', (tester) async {
    await _open(tester, ReviewMode.translation, locale: const Locale('fr'));
    expect(find.text('Jeg spiser et eple.'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Jeg spiste et eple');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Jeg spiser et eple.'), findsOneWidget);
    expect(find.text('Jeg spiste et eple', findRichText: true), findsOneWidget);
    expect(find.text('Bien'), findsOneWidget);
  });
}
