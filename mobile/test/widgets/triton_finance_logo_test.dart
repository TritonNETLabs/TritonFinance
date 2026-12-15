import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:triton_finance_mobile/theme/triton_finance_theme.dart';
import 'package:triton_finance_mobile/widgets/triton_finance_logo.dart';

void main() {
  testWidgets('renders the logomark at the requested size under the Triton Finance theme',
      (tester) async {
    // Building under TritonFinanceTheme.dark exercises the TritonFinanceColors lookup that themes
    // the wordmark's `currentColor` strokes — the regression guard for routing
    // every logomark consumer through TritonFinanceLogo rather than a bare SvgPicture.
    await tester.pumpWidget(
      MaterialApp(
        theme: TritonFinanceTheme.dark,
        home: const Scaffold(body: Center(child: TritonFinanceLogo(size: 40))),
      ),
    );

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(svg.width, 40);
    expect(svg.height, 40);
  });
}
