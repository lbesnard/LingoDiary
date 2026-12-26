import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lingodiary_app/l10n/app_localizations.dart';
import 'package:lingodiary_app/main.dart';
import 'package:lingodiary_app/screens/login_screen.dart';
import 'package:lingodiary_app/services/api_service.dart';
import 'package:lingodiary_app/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'server_url': 'http://server'});
    AuthService.cachedToken = null;
    FlutterSecureStorage.setMockInitialValues({'jwt_token': 'old'});
  });

  /// Asks for the lessons; the server answers with a renewed token.
  Future<void> getLessons({Future<void> Function()? meanwhile}) =>
      http.runWithClient(
        ApiService.getLessons,
        () => MockClient((request) async {
          await meanwhile?.call();
          return http.Response(jsonEncode({'lessons': []}), 200,
              request: request, headers: {'x-renewed-token': 'new'});
        }),
      );

  test('a renewed token replaces the stored one', () async {
    await getLessons();
    expect(await AuthService.getToken(), 'new');
  });

  test('a renewed token does not undo a sign-out', () async {
    await getLessons(meanwhile: AuthService.clearSession);
    expect(await AuthService.getToken(), isNull);
  });

  testWidgets('a spinner shows until the app is ready', (tester) async {
    final ready = Completer<void>();
    await tester.pumpWidget(StartGate(
        ready: ready.future, child: const MaterialApp(home: Text('app'))));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    ready.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('app'), findsOneWidget);
  });

  testWidgets('the eye button shows and hides the password', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: LoginScreen(),
    ));
    await tester.pumpAndSettle();
    bool hidden() => tester
        .widget<EditableText>(find.descendant(
            of: find.widgetWithText(TextFormField, 'Password'),
            matching: find.byType(EditableText)))
        .obscureText;

    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(hidden(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(hidden(), isTrue);
  });
}
