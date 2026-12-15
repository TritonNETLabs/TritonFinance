import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triton_finance_mobile/theme/triton_finance_theme.dart';
import 'package:triton_finance_mobile/theme/triton_finance_tokens.dart';
import 'package:triton_finance_mobile/widgets/money_text.dart';

void main() {
  group('TritonFinanceMoney.trendForAmount', () {
    test('null amount is neutral', () {
      expect(TritonFinanceMoney.trendForAmount(null), MoneyTrend.neutral);
    });

    test('positive and zero are inflow, negative is outflow', () {
      expect(TritonFinanceMoney.trendForAmount(12.5), MoneyTrend.inflow);
      expect(TritonFinanceMoney.trendForAmount(0), MoneyTrend.inflow);
      expect(TritonFinanceMoney.trendForAmount(-3), MoneyTrend.outflow);
    });
  });

  Future<BuildContext> pumpContext(WidgetTester tester, ThemeData theme) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return captured;
  }

  group('TritonFinanceMoney.color resolves design-system tokens', () {
    testWidgets('light theme maps trends to success/destructive/subdued',
        (tester) async {
      final context = await pumpContext(tester, TritonFinanceTheme.light);
      expect(TritonFinanceMoney.color(context, MoneyTrend.inflow),
          TritonFinanceTokens.light.success);
      expect(TritonFinanceMoney.color(context, MoneyTrend.outflow),
          TritonFinanceTokens.light.destructive);
      expect(TritonFinanceMoney.color(context, MoneyTrend.neutral),
          TritonFinanceTokens.light.textSubdued);
    });

    testWidgets('dark theme resolves the dark palette', (tester) async {
      final context = await pumpContext(tester, TritonFinanceTheme.dark);
      expect(
          TritonFinanceMoney.color(context, MoneyTrend.inflow), TritonFinanceTokens.dark.success);
      expect(TritonFinanceMoney.color(context, MoneyTrend.outflow),
          TritonFinanceTokens.dark.destructive);
    });
  });

  group('MoneyText', () {
    testWidgets('applies semantic color and tabular figures', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TritonFinanceTheme.light,
          home: const Scaffold(
            body: MoneyText('+\$10.00', trend: MoneyTrend.inflow),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('+\$10.00'));
      expect(text.style?.color, TritonFinanceTokens.light.success);
      expect(text.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()));
    });
  });
}
