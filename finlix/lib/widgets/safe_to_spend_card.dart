import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/logic/daily_allowance.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import 'animated_amount.dart';
import 'glass_card.dart';

/// Kartu "Aman dipakai hari ini" di Home; ketuk untuk membuka halaman Budget.
class SafeToSpendCard extends StatelessWidget {
  const SafeToSpendCard({super.key, required this.data, this.onTap});

  final DailyAllowance data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final overBudget = data.budgetExceeded;
    final overToday = !overBudget && data.leftToday < 0;
    final bad = overBudget || overToday;
    final amount = overBudget ? data.remainingBudget.abs() : data.leftToday.abs();
    final title = overBudget
        ? 'safe.over_budget'
        : overToday
            ? 'safe.over_today'
            : 'safe.title';
    final used = data.budget <= 0 ? 0.0 : (data.spentInPeriod / data.budget).clamp(0.0, 1.0);

    return GlassCard(
      blur: false,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.t(title),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedAmount(
                        value: amount,
                        format: AppFormatters.formatCurrency,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: bad ? AppColors.expense : AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: used,
              minHeight: 7,
              backgroundColor: AppColors.trackSurface,
              color: used >= 0.8 ? AppColors.expense : AppColors.accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            overBudget
                ? AppStrings.t('safe.days_left', args: {'n': '${data.daysLeft}'})
                : AppStrings.t('safe.detail', args: {
                    'left': AppFormatters.formatCurrency(data.remainingBudget),
                    'n': '${data.daysLeft}',
                  }),
            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textMuted),
          ),
          if (data.reserved > 0 && !overBudget)
            Text(
              AppStrings.t('safe.reserved', args: {
                'amount': AppFormatters.formatCurrency(data.reserved),
              }),
              style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }
}
