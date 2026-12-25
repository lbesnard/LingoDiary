import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingodiary_app/l10n/app_localizations.dart';
import 'package:lingodiary_app/services/generation_manager.dart';
import 'package:lingodiary_app/theme.dart';
import 'package:lingodiary_app/widgets/status_banners.dart';

void main() {
  testWidgets('the banner follows lesson creation', (tester) async {
    final generation = GenerationManager.instance;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: const [AppLocalizations.delegate],
      home: const Scaffold(body: GenerationBanner()),
    ));
    expect(find.byType(Text), findsNothing);

    generation.setPhase(GenerationPhase.running);
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);

    generation.setPhase(GenerationPhase.failed);
    await tester.pump();
    expect(find.textContaining('could not be created'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.byType(Text), findsNothing);
  });
}
