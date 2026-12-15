import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triton_finance_mobile/theme/triton_finance_theme.dart';
import 'package:triton_finance_mobile/theme/triton_finance_tokens.dart';
import 'package:triton_finance_mobile/widgets/triton_finance_card.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child,
      {Brightness brightness = Brightness.light}) {
    return tester.pumpWidget(
      MaterialApp(
        theme:
            brightness == Brightness.light ? TritonFinanceTheme.light : TritonFinanceTheme.dark,
        home: Scaffold(body: child),
      ),
    );
  }

  BoxDecoration decorationOf(WidgetTester tester) => tester
      .widget<Container>(
        find
            .descendant(of: find.byType(TritonFinanceCard), matching: find.byType(Container))
            .first,
      )
      .decoration as BoxDecoration;

  // Brightness-aware by contract — assert the chrome resolves the right palette
  // in both themes so a token regression in either mode is caught.
  for (final (brightness, tokens) in [
    (Brightness.light, TritonFinanceTokens.light),
    (Brightness.dark, TritonFinanceTokens.dark),
  ]) {
    testWidgets('paints the Triton Finance card chrome from tokens (${brightness.name})',
        (tester) async {
      await pump(tester, const TritonFinanceCard(child: Text('Body')),
          brightness: brightness);

      final deco = decorationOf(tester);
      expect(deco.color, tokens.container);
      expect((deco.border as Border).top.color, tokens.borderSecondary);
      expect(deco.borderRadius, BorderRadius.circular(TritonFinanceTokens.radiusLg));
      expect(deco.boxShadow, tokens.shadowXs);
      expect(find.text('Body'), findsOneWidget);
    });
  }

  testWidgets('elevated: false drops the shadow', (tester) async {
    await pump(tester, const TritonFinanceCard(elevated: false, child: Text('Body')));
    expect(decorationOf(tester).boxShadow, isNull);
  });

  testWidgets('onTap fires and is clipped to the card (InkWell present)',
      (tester) async {
    var taps = 0;
    await pump(
      tester,
      TritonFinanceCard(onTap: () => taps++, child: const Text('Tap me')),
    );
    final inkWell = tester.widget<InkWell>(find.byType(InkWell));
    expect(inkWell.borderRadius, BorderRadius.circular(TritonFinanceTokens.radiusLg));
    await tester.tap(find.text('Tap me'));
    expect(taps, 1);
  });

  testWidgets('is non-interactive without onTap (no InkWell)', (tester) async {
    await pump(tester, const TritonFinanceCard(child: Text('Body')));
    expect(find.byType(InkWell), findsNothing);
  });
}
