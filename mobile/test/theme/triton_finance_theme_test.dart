import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:triton_finance_mobile/main.dart';
import 'package:triton_finance_mobile/theme/triton_finance_theme.dart';
import 'package:triton_finance_mobile/theme/triton_finance_tokens.dart';

void main() {
  test('light theme uses Triton Finance token values', () {
    final theme = TritonFinanceTheme.light;

    expect(theme.brightness, Brightness.light);
    expect(theme.textTheme.bodyMedium?.fontFamily, TritonFinanceTokens.fontSans);
    expect(theme.colorScheme.primary, TritonFinanceTokens.light.link);
    expect(theme.colorScheme.onPrimary, TritonFinanceTokens.light.textInverse);
    expect(theme.colorScheme.primaryContainer, TritonFinanceTokens.light.surfaceInset);
    expect(theme.colorScheme.onPrimaryContainer, TritonFinanceTokens.light.textPrimary);
    expect(theme.colorScheme.secondary, TritonFinanceTokens.light.info);
    expect(theme.colorScheme.onSecondary, TritonFinanceTokens.light.textInverse);
    expect(theme.colorScheme.secondaryContainer, TritonFinanceTokens.light.surfaceInset);
    expect(
        theme.colorScheme.onSecondaryContainer, TritonFinanceTokens.light.textPrimary);
    expect(theme.colorScheme.surface, TritonFinanceTokens.light.surface);
    expect(theme.colorScheme.onSurface, TritonFinanceTokens.light.textPrimary);
    expect(theme.colorScheme.error, TritonFinanceTokens.light.destructive);
    expect(
        theme.colorScheme.errorContainer, TritonFinanceTokens.light.destructiveSubtle);
    expect(theme.colorScheme.onErrorContainer, TritonFinanceTokens.light.textPrimary);
    expect(theme.scaffoldBackgroundColor, TritonFinanceTokens.light.surface);
    expect(theme.cardTheme.color, TritonFinanceTokens.light.container);
    expect(theme.floatingActionButtonTheme.backgroundColor,
        TritonFinanceTokens.light.buttonPrimary);
    expect(theme.floatingActionButtonTheme.foregroundColor,
        TritonFinanceTokens.light.textInverse);
    expect(
      theme.elevatedButtonTheme.style?.minimumSize?.resolve({}),
      const Size(double.infinity, 50),
    );
  });

  test('dark theme uses Triton Finance token values', () {
    final theme = TritonFinanceTheme.dark;

    expect(theme.brightness, Brightness.dark);
    expect(theme.textTheme.bodyMedium?.fontFamily, TritonFinanceTokens.fontSans);
    expect(theme.colorScheme.primary, TritonFinanceTokens.dark.link);
    expect(theme.colorScheme.onPrimary, TritonFinanceTokens.dark.textInverse);
    expect(theme.colorScheme.primaryContainer, TritonFinanceTokens.dark.surfaceInset);
    expect(theme.colorScheme.onPrimaryContainer, TritonFinanceTokens.dark.textPrimary);
    expect(theme.colorScheme.secondary, TritonFinanceTokens.dark.info);
    expect(theme.colorScheme.onSecondary, TritonFinanceTokens.dark.textInverse);
    expect(theme.colorScheme.secondaryContainer, TritonFinanceTokens.dark.surfaceInset);
    expect(theme.colorScheme.onSecondaryContainer, TritonFinanceTokens.dark.textPrimary);
    expect(theme.colorScheme.surface, TritonFinanceTokens.dark.surface);
    expect(theme.colorScheme.onSurface, TritonFinanceTokens.dark.textPrimary);
    expect(theme.colorScheme.error, TritonFinanceTokens.dark.destructive);
    expect(theme.colorScheme.errorContainer, TritonFinanceTokens.dark.destructiveSubtle);
    expect(theme.colorScheme.onErrorContainer, TritonFinanceTokens.dark.textPrimary);
    expect(theme.scaffoldBackgroundColor, TritonFinanceTokens.dark.surface);
    expect(theme.cardTheme.color, TritonFinanceTokens.dark.container);
    expect(theme.floatingActionButtonTheme.backgroundColor,
        TritonFinanceTokens.dark.buttonPrimary);
    expect(theme.floatingActionButtonTheme.foregroundColor,
        TritonFinanceTokens.dark.textInverse);
    expect(
      theme.elevatedButtonTheme.style?.minimumSize?.resolve({}),
      const Size(double.infinity, 50),
    );
  });

  testWidgets('app wires Triton Finance light and dark themes', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const TritonFinanceApp());

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme?.colorScheme.surface, TritonFinanceTokens.light.surface);
    expect(materialApp.darkTheme?.colorScheme.surface, TritonFinanceTokens.dark.surface);
    expect(materialApp.themeMode, ThemeMode.system);
  });
}
