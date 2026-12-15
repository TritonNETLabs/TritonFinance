import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:triton_finance_mobile/l10n/app_localizations.dart';
import 'package:triton_finance_mobile/providers/privacy_provider.dart';
import 'package:triton_finance_mobile/theme/triton_finance_theme.dart';
import 'package:triton_finance_mobile/theme/triton_finance_tokens.dart';
import 'package:triton_finance_mobile/widgets/net_worth_card.dart';

void main() {
  Future<void> pump(WidgetTester tester, {Brightness brightness = Brightness.light}) {
    return tester.pumpWidget(
      ChangeNotifierProvider<PrivacyProvider>(
        create: (_) => PrivacyProvider(initialHidden: false),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme:
              brightness == Brightness.light ? TritonFinanceTheme.light : TritonFinanceTheme.dark,
          home: Scaffold(
            body: NetWorthCard(
              assetTotalsByCurrency: const {'USD': 125000.0},
              liabilityTotalsByCurrency: const {'USD': 32000.0},
              currentFilter: AccountFilter.all,
              onFilterChanged: (_) {},
              formatAmount: (currency, amount) =>
                  '\$${amount.toStringAsFixed(0)} $currency',
              netWorthFormatted: '\$93,000',
            ),
          ),
        ),
      ),
    );
  }

  // The hero card must resolve the canonical Triton Finance card chrome (mirrors
  // TritonFinanceCard) in both themes, so a token regression in either mode is caught.
  for (final (brightness, tokens) in [
    (Brightness.light, TritonFinanceTokens.light),
    (Brightness.dark, TritonFinanceTokens.dark),
  ]) {
    testWidgets('net worth card paints Triton Finance card chrome from tokens (${brightness.name})',
        (tester) async {
      await pump(tester, brightness: brightness);

      final deco = tester
          .widget<Container>(
            find.byKey(const ValueKey('netWorthCardChrome')),
          )
          .decoration as BoxDecoration;

      expect(deco.color, tokens.container);
      expect((deco.border as Border).top.color, tokens.borderSecondary);
      expect(deco.borderRadius, BorderRadius.circular(TritonFinanceTokens.radiusLg));
      expect(deco.boxShadow, tokens.shadowXs);
      expect(find.text('\$93,000'), findsOneWidget);
    });
  }
}
