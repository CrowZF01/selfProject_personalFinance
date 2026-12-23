import 'package:flutter/material.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/logic/daily_allowance.dart';
import '../../core/logic/recurrence.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/amount_input.dart';
import '../../core/utils/budget_period.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/safe_to_spend_card.dart';
import '../../widgets/sticker_icon.dart';
import '../../widgets/sub_page.dart';

/// Budget total dan batas per kategori untuk periode yang sedang berjalan.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  DailyAllowance? _allowance;
  Map<String, double> _limits = {};
  Map<String, double> _spent = {};
  String _period = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = DbHelper.instance;
    final now = DateTime.now();
    final transactions = await db.getAllTransactions();
    final recurring = await db.getRecurring();
    final limits = await db.getCategoryBudgets();
    final budget = await db.getMonthlyBudget();
    final salaryDay = await db.getSalaryDay();
    final period = BudgetPeriod.current(now, salaryDay);
    final spent = <String, double>{};
    for (final t in transactions) {
      if (t.type != TransactionType.expense || !period.contains(t.date)) continue;
      spent.update(t.categoryId, (v) => v + t.amount, ifAbsent: () => t.amount);
    }
    if (!mounted) return;
    setState(() {
      _limits = limits;
      _spent = spent;
      _period = period.label();
      _allowance = DailyAllowance.compute(
        transactions: transactions,
        budget: budget,
        salaryDay: salaryDay,
        now: now,
        reserved: Recurrence.reservedExpenses(recurring, now, period.end),
      );
    });
  }

  Future<void> _editAmount({
    required String title,
    required double? current,
    required Future<void> Function(double value) onSave,
    bool allowEmpty = false,
    String? hint,
  }) async {
    final ctrl = TextEditingController(text: AmountInput.initial(current));
    String? error;
    final value = await showPastelSheet<double>(
      context,
      title: title,
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: AmountInput.keyboard,
            inputFormatters: AmountInput.formatters,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              prefixText: AppFormatters.currencySymbol,
              hintText: '0',
              helperText: hint,
              errorText: error,
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: AppStrings.t('common.save'),
            onPressed: () {
              final v = AmountInput.parse(ctrl.text) ?? 0;
              if (v <= 0 && !allowEmpty) {
                setState(() => error = AppStrings.t('add.invalid_amount'));
                return;
              }
              Navigator.pop(ctx, v);
            },
          ),
        ],
      ),
    );
    if (value == null) return;
    await onSave(value);
    Haptics.success();
    NotificationService.instance.refreshUnreadCount();
    await _load();
  }

  void _editLimit(CategoryModel c) {
    _editAmount(
      title: AppStrings.t('budget.limit_for', args: {
        'name': AppStrings.category(c.id, fallback: c.name),
      }),
      current: _limits[c.id],
      allowEmpty: true,
      hint: AppStrings.t('budget.limit_hint'),
      onSave: (v) => DbHelper.instance.setCategoryBudget(c.id, v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = _allowance;
    final cats = DefaultCategories.forType(expense: true)
      ..sort((x, y) {
        // Yang punya batas di atas, lalu yang pengeluarannya terbesar.
        final byLimit =
            (_limits.containsKey(y.id) ? 1 : 0) - (_limits.containsKey(x.id) ? 1 : 0);
        return byLimit != 0 ? byLimit : (_spent[y.id] ?? 0).compareTo(_spent[x.id] ?? 0);
      });
    final allocated = _limits.values.fold<double>(0, (s, v) => s + v);

    return SubPage(
      title: AppStrings.t('budget.title'),
      loading: a == null,
      children: a == null
          ? const []
          : [
              SafeToSpendCard(data: a),
              const SizedBox(height: 12),
              GlassCard(
                blur: false,
                radius: 22,
                padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
                onTap: () => _editAmount(
                  title: AppStrings.t('budget.total'),
                  current: a.budget,
                  onSave: DbHelper.instance.setMonthlyBudget,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppStrings.t('budget.total')} · $_period',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Text(
                            AppFormatters.formatCurrency(a.budget),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.onSurface,
                            ),
                          ),
                          if (allocated > a.budget)
                            Text(
                              AppStrings.t('budget.over_allocated', args: {
                                'amount': AppFormatters.formatCurrency(allocated),
                              }),
                              style: TextStyle(fontSize: 12, color: AppColors.expense),
                            ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_outlined, size: 20, color: AppColors.accentOnSoft),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                AppStrings.t('budget.per_category'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              for (final c in cats) _row(c),
            ],
    );
  }

  Widget _row(CategoryModel c) {
    final spent = _spent[c.id] ?? 0;
    final limit = _limits[c.id];
    final ratio = limit == null ? 0.0 : spent / limit;
    final over = limit != null && spent > limit;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        blur: false,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onTap: () => _editLimit(c),
        child: Row(
          children: [
            StickerIcon.category(c.id, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.category(c.id, fallback: c.name),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    limit == null
                        ? AppStrings.t('budget.no_limit', args: {
                            'spent': AppFormatters.formatCurrency(spent),
                          })
                        : AppStrings.t(over ? 'budget.row_over' : 'budget.row', args: {
                            'spent': AppFormatters.formatCurrency(spent),
                            'limit': AppFormatters.formatCurrency(limit),
                            'over': AppFormatters.formatCurrency(spent - limit),
                          }),
                    style: TextStyle(
                      fontSize: 12,
                      color: over ? AppColors.expense : AppColors.textMuted,
                    ),
                  ),
                  if (limit != null) ...[
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: AppColors.trackSurface,
                        color: ratio >= 0.8 ? AppColors.expense : AppColors.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              limit == null ? Icons.add_rounded : Icons.edit_outlined,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
