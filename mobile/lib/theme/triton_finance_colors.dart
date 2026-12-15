import 'package:flutter/material.dart';

import 'triton_finance_tokens.dart';

/// Exposes the full Triton Finance design-system palette to widgets in a brightness-aware
/// way. The generated [TritonFinanceTokenPalette] carries semantic colors (success,
/// destructive, textSubdued, …) that the base [ColorScheme] does not, so without
/// this extension widgets have to branch on `Theme.of(context).brightness` and
/// reach into `TritonFinanceTokens.light`/`TritonFinanceTokens.dark` by hand. Registering the
/// active palette here lets them resolve the correct token via
/// `TritonFinanceColors.of(context).palette.success` instead.
@immutable
class TritonFinanceColors extends ThemeExtension<TritonFinanceColors> {
  const TritonFinanceColors(this.palette);

  final TritonFinanceTokenPalette palette;

  /// The active palette for [context]. Falls back to the palette matching the
  /// active brightness if the extension is missing (e.g. a widget built outside
  /// [TritonFinanceTheme] in a test), so dark surfaces don't get light-palette colors.
  static TritonFinanceColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<TritonFinanceColors>() ??
        TritonFinanceColors(
          theme.brightness == Brightness.dark
              ? TritonFinanceTokens.dark
              : TritonFinanceTokens.light,
        );
  }

  @override
  TritonFinanceColors copyWith({TritonFinanceTokenPalette? palette}) {
    return TritonFinanceColors(palette ?? this.palette);
  }

  @override
  TritonFinanceColors lerp(ThemeExtension<TritonFinanceColors>? other, double t) {
    // Design tokens are a discrete light/dark pair; a mid-transition blend of
    // every semantic color is not meaningful, so swap at the midpoint.
    if (other is! TritonFinanceColors) {
      return this;
    }
    return t < 0.5 ? this : other;
  }
}
