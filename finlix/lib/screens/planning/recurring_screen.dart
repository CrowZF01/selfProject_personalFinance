import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/art/sticker_art.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/logic/recurrence.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/recurring_runner.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/amount_input.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/haptics.dart';
import '../../models/account_model.dart';
import '../../models/recurring_model.dart';
import '../../models/transaction_model.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/sticker_icon.dart';
import '../../widgets/sub_page.dart';

/// Kelola transaksi berulang (kos, langganan, gaji).
class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key});

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen> {
  List<RecurringModel> _items = [];
  List<AccountModel> _accounts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await DbHelper.instance.getRecurring();
    final accounts = await DbHelper.instance.getAccounts();
    if (!mounted) return;
    setState(() {
      _items = items;
      _accounts = accounts;
      _loading = false;
    });
  }

  /// Setelah disimpan: catat yang sudah jatuh tempo, lalu segarkan notifikasi dan daftar.
  Future<void> _afterChange() async {
    await RecurringRunner.run();
    NotificationService.instance.refreshUnreadCount();
    await _load();
  }

  Future<void> _edit([RecurringModel? item]) async {
    final result = await _showEditor(context, item, _accounts);
    if (result == null) return;
    await DbHelper.instance.saveRecurring(result);
    Haptics.success();
    await _afterChange();
  }

  Future<void> _toggle(RecurringModel item, bool active) async {
    Haptics.tap();
    var next = item.copyWith(active: active);
    if (active) {
      // Jangan mencatat jatuh tempo yang terlewat selama jadwal dijeda.
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      while (next.nextDate.isBefore(today)) {
        next = next.copyWith(
          nextDate: Recurrence.next(next.nextDate, next.frequency, next.anchorDay),
        );
      }
    }
    await DbHelper.instance.saveRecurring(next);
    await _afterChange();
  }

  Future<void> _delete(RecurringModel item) async {
    final ok = await confirmAction(
      context,
      title: AppStrings.t('rec.delete_title', args: {'name': item.title}),
      body: AppStrings.t('rec.delete_body'),
      ok: AppStrings.t('common.delete'),
      cancel: AppStrings.t('common.cancel'),
    );
    if (!ok) return;
    await DbHelper.instance.deleteRecurring(item.id!);
    await _afterChange();
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: AppStrings.t('rec.title'),
      loading: _loading,
      onAdd: _edit,
      addLabel: AppStrings.t('rec.add'),
      children: [
        Text(
          AppStrings.t('rec.intro'),
          style: TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),
        if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: Column(
              children: [
                const ReactiveShiba(pose: ShibaPose.sleepy, size: 130),
                const SizedBox(height: 12),
                Text(
                  AppStrings.t('rec.empty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.onSurface),
                ),
              ],
            ),
          ),
        for (final r in _items) _tile(r),
      ],
    );
  }

  Widget _tile(RecurringModel r) {
    final expense = r.type == TransactionType.expense;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: r.active ? 1 : 0.55,
        child: GlassCard(
          blur: false,
          radius: 22,
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          onTap: () => _edit(r),
          child: Row(
            children: [
              StickerIcon.category(r.categoryId, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      '${expense ? '-' : '+'}${AppFormatters.formatCurrency(r.amount)} · '
                      '${AppStrings.t('rec.${r.frequency.name}')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: expense ? AppColors.expense : AppColors.income,
                      ),
                    ),
                    Text(
                      r.active
                          ? AppStrings.t('rec.next', args: {
                              'date': DateFormat('d MMM yyyy').format(r.nextDate),
                            })
                          : AppStrings.t('rec.paused'),
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Switch(
                value: r.active,
                activeThumbColor: AppColors.accent,
                onChanged: (v) => _toggle(r, v),
              ),
              IconButton(
                tooltip: AppStrings.t('common.delete'),
                onPressed: () => _delete(r),
                icon: Icon(Icons.delete_outline_rounded, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<RecurringModel?> _showEditor(
  BuildContext context,
  RecurringModel? existing,
  List<AccountModel> accounts,
) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final title = TextEditingController(text: existing?.title ?? '');
  final amount = TextEditingController(text: AmountInput.initial(existing?.amount));
  var expense = existing == null || existing.type == TransactionType.expense;
  var category = existing?.categoryId ?? 'cat_bills';
  var account = accounts.any((a) => a.id == existing?.accountId)
      ? existing!.accountId
      : (accounts.isEmpty ? null : accounts.first.id);
  var frequency = existing?.frequency ?? RecurringFrequency.monthly;
  var date = existing?.nextDate ?? today;
  var dateChanged = existing == null;
  String? error;

  return showPastelSheet<RecurringModel>(
    context,
    title: AppStrings.t(existing == null ? 'rec.add' : 'rec.edit'),
    builder: (ctx, setState) {
      final cats = DefaultCategories.forType(expense: expense, include: category);

      void save() {
        final value = AmountInput.parse(amount.text);
        if (value == null || value <= 0) {
          setState(() => error = AppStrings.t('add.invalid_amount'));
          return;
        }
        final name = title.text.trim();
        Navigator.pop(
          ctx,
          RecurringModel(
            id: existing?.id,
            title: name.isEmpty ? AppStrings.category(category) : name,
            amount: value,
            type: expense ? TransactionType.expense : TransactionType.income,
            categoryId: category,
            accountId: account,
            frequency: frequency,
            nextDate: date,
            anchorDay: existing == null || dateChanged || frequency != existing.frequency
                ? date.day
                : existing.anchorDay,
            active: existing?.active ?? true,
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final e in [true, false])
                PillChoice(
                  label: AppStrings.t(e ? 'common.expense' : 'common.income'),
                  selected: expense == e,
                  onTap: () => setState(() {
                    if (expense == e) return;
                    expense = e;
                    category = e ? 'cat_bills' : 'cat_salary';
                  }),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: amount,
            keyboardType: AmountInput.keyboard,
            inputFormatters: AmountInput.formatters,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: AppStrings.t('add.amount'),
              prefixText: AppFormatters.currencySymbol,
              errorText: error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: title,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: AppStrings.t('rec.name'),
              hintText: AppStrings.category(category),
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          _label('add.category'),
          SizedBox(
            height: 50,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cats.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final c = cats[i];
                final selected = c.id == category;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: AppStrings.category(c.id, fallback: c.name),
                  child: GestureDetector(
                    onTap: () => setState(() => category = c.id),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.accent : Colors.transparent,
                          width: 2.4,
                        ),
                      ),
                      child: StickerIcon.category(c.id, size: 40),
                    ),
                  ),
                );
              },
            ),
          ),
          Text(
            AppStrings.category(category),
            style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          _label('rec.how_often'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in RecurringFrequency.values)
                PillChoice(
                  label: AppStrings.t('rec.${f.name}'),
                  selected: frequency == f,
                  onTap: () => setState(() => frequency = f),
                ),
            ],
          ),
          const SizedBox(height: 14),
          _label(existing == null ? 'rec.start' : 'rec.next_date'),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: ctx,
                initialDate: date.isBefore(today) ? today : date,
                firstDate: today,
                lastDate: DateTime(2035, 12, 31),
              );
              if (picked != null) {
                setState(() {
                  date = picked;
                  dateChanged = true;
                });
              }
            },
            icon: const StickerIcon('act_date', size: 22, bare: true),
            label: Text(DateFormat('EEEE, d MMMM yyyy').format(date)),
          ),
          if (accounts.length > 1) ...[
            const SizedBox(height: 14),
            _label('add.wallet'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in accounts)
                  PillChoice(
                    label: a.name,
                    sticker: StickerArt.forEmoji(a.emoji),
                    selected: a.id == account,
                    onTap: () => setState(() => account = a.id),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          PrimaryButton(label: AppStrings.t('common.save'), onPressed: save),
        ],
      );
    },
  );
}

Widget _label(String key) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        AppStrings.t(key),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
