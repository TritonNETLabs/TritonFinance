import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/account.dart';
import '../providers/privacy_provider.dart';
import '../theme/triton_finance_colors.dart';
import '../theme/triton_finance_tokens.dart';
import '../utils/account_type_label.dart';
import '../utils/money_masker.dart';
import 'money_text.dart';
import 'triton_finance_card.dart';
import 'triton_finance_icon.dart';

class AccountCard extends StatelessWidget {
  final Account account;
  final VoidCallback? onTap;
  final VoidCallback? onSwipe;

  const AccountCard({
    super.key,
    required this.account,
    this.onTap,
    this.onSwipe,
  });

  String _getAccountIconName() {
    switch (account.accountType) {
      case 'depository':
        return TritonFinanceIcons.landmark;
      case 'credit_card':
        return TritonFinanceIcons.creditCard;
      case 'investment':
        return TritonFinanceIcons.trendingUp;
      case 'loan':
        return TritonFinanceIcons.receipt;
      case 'property':
        return TritonFinanceIcons.house;
      case 'vehicle':
        return TritonFinanceIcons.car;
      case 'crypto':
        return TritonFinanceIcons.bitcoin;
      case 'other_asset':
        return TritonFinanceIcons.shapes;
      case 'other_liability':
        return TritonFinanceIcons.handCoins;
      default:
        return TritonFinanceIcons.wallet;
    }
  }

  Color _getAccountColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (account.isAsset) {
      return TritonFinanceColors.of(context).palette.success;
    } else if (account.isLiability) {
      return TritonFinanceColors.of(context).palette.destructive;
    }
    return colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accountColor = _getAccountColor(context);
    final hideAmounts = context.watch<PrivacyProvider>().hidden;

    final cardContent = TritonFinanceCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: onTap,
      child: Row(
        children: [
          // Account icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accountColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TritonFinanceIcon(
              _getAccountIconName(),
              color: accountColor,
              size: TritonFinanceIconSize.lg,
            ),
          ),
          const SizedBox(width: 16),

          // Account info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: TritonFinanceTokens.weightMedium,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  localizedAccountType(
                      AppLocalizations.of(context), account.accountType),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          // Balance
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                MoneyMasker.mask(account.balance, hidden: hideAmounts),
                style: TritonFinanceMoney.tabular(
                  Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: TritonFinanceTokens.weightMedium,
                    color: account.isLiability
                        ? TritonFinanceColors.of(context).palette.destructive
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                account.currency,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    // If onSwipe is provided, wrap with Dismissible
    if (onSwipe != null) {
      return Dismissible(
        key: Key('account_${account.id}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (direction) async {
          // Don't actually dismiss, just trigger the swipe action
          onSwipe?.call();
          return false; // Don't remove the item
        },
        background: Container(
          margin: const EdgeInsets.only(bottom: 12),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(TritonFinanceTokens.radiusLg),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TritonFinanceIcon(
                TritonFinanceIcons.receipt,
                color: Colors.white,
                size: TritonFinanceIconSize.xl,
              ),
              SizedBox(height: 4),
              Text(
                'Transactions',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
        child: cardContent,
      );
    }

    return cardContent;
  }
}
