import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/data/default_categories.dart';
import '../../core/database/db_helper.dart';
import '../../core/utils/formatters.dart';
import '../../models/account_model.dart';
import '../../models/transaction_model.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_motion.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pastel_background.dart';
import '../../widgets/shiba_mascot.dart';
import '../../widgets/sticker_icon.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionModel? initialTransaction;

  const AddTransactionScreen({
    super.key,
    this.initialTransaction,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  bool _isExpense = true;
  String _amount = '18.50';
  String _note = 'Coffee';
  int _selectedCategoryIndex = 0;
  DateTime? _selectedDate;
  List<AccountModel> _accounts = [];
  int? _accountId;

  DateTime get selectedDate => _selectedDate ?? DateTime.now();

  Future<void> _loadAccounts() async {
    final accounts = await DbHelper.instance.getAccounts();
    final defaultId = await DbHelper.instance.getDefaultAccountId();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      final wanted = _accountId ?? defaultId;
      _accountId = accounts.any((a) => a.id == wanted) ? wanted : defaultId;
    });
  }

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialTransaction?.accountId;
    _loadAccounts();
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      _isExpense = tx.type == TransactionType.expense;
      _selectedDate = tx.date;
      _note = (tx.note != null && tx.note!.isNotEmpty) ? tx.note! : tx.title;
      if (AppFormatters.isIdr) {
        _amount = tx.amount.round().toString();
      } else {
        _amount = (tx.amount % 1 == 0)
            ? tx.amount.toInt().toString()
            : tx.amount.toStringAsFixed(2);
      }

      final list = _isExpense
          ? DefaultCategories.expenseCategories
          : DefaultCategories.incomeCategories;
      final idx = list.indexWhere((c) => c.id == tx.categoryId);
      if (idx != -1) {
        _selectedCategoryIndex = idx;
      }
    } else {
      _selectedDate = DateTime.now();
      _amount = AppFormatters.isIdr ? '25000' : '18.50';
    }
  }

  String get _displayAmount {
    if (AppFormatters.isIdr) {
      final parsed = double.tryParse(_amount) ?? 0;
      return NumberFormat('#,##0', 'id_ID').format(parsed.round());
    }
    return _amount;
  }

  List<Map<String, dynamic>> get _categories {
    final list = _isExpense
        ? DefaultCategories.expenseCategories
        : DefaultCategories.incomeCategories;
    return list
        .map((c) => {
              'id': c.id,
              'label': AppStrings.category(c.id, fallback: c.name),
              'icon': c.icon,
              'color': c.color,
              'bgColor': _isExpense
                  ? AppColors.pastelOrange
                  : AppColors.mintAccentBg,
            })
        .toList();
  }

  void _onKeyPress(String val) {
    setState(() {
      if (val == 'C') {
        _amount = '0';
      } else if (val == 'DEL') {
        if (_amount.isNotEmpty && _amount != '0') {
          _amount = _amount.substring(0, _amount.length - 1);
          if (_amount.isEmpty) _amount = '0';
        }
      } else if (val == '.') {
        if (AppFormatters.isIdr) return; // IDR has no decimals
        if (!_amount.contains('.')) {
          _amount = '$_amount.';
        }
      } else if (val == '000') {
        if (_amount != '0') {
          _amount = '${_amount}000';
        }
      } else if (val == '00') {
        if (_amount != '0') {
          if (_amount.contains('.')) {
            final parts = _amount.split('.');
            if (parts.length > 1 && parts[1].length < 2) {
              final needed = 2 - parts[1].length;
              if (needed == 2) {
                _amount = '${_amount}00';
              } else if (needed == 1) {
                _amount = '${_amount}0';
              }
            }
          } else {
            _amount = '${_amount}00';
          }
        }
      } else {
        // Number key (0-9)
        if (!AppFormatters.isIdr && _amount.contains('.')) {
          final parts = _amount.split('.');
          if (parts.length > 1 && parts[1].length >= 2) {
            // Already has 2 decimal digits, prevent extra digits
            return;
          }
        }
        if (_amount == '0') {
          _amount = val;
        } else {
          _amount = '$_amount$val';
        }
      }
    });
  }

  void _showEditNoteDialog() {
    final controller = TextEditingController(text: _note);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppStrings.t('add.note_title'),
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: AppStrings.t('add.note_field'),
            filled: true,
            fillColor: AppColors.cardSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.t('common.cancel'),
                style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              setState(() {
                final text = controller.text.trim();
                _note = text.isNotEmpty ? text : _categories[_selectedCategoryIndex]['label'];
              });
              Navigator.pop(context);
            },
            child: Text(AppStrings.t('common.save'),
                style: TextStyle(
                    color: AppColors.accentText, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final check = DateTime(date.year, date.month, date.day);

    if (check == today) {
      return AppStrings.t('common.today');
    } else if (check == yesterday) {
      return AppStrings.t('common.yesterday');
    } else if (check.year == now.year) {
      return DateFormat('d MMM').format(date);
    } else {
      return DateFormat('d MMM yyyy').format(date);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (pickerCtx, child) {
        return Theme(
          data: Theme.of(pickerCtx).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.background,
              onSurface: AppColors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final now = DateTime.now();
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
          now.second,
        );
      });
    }
  }

  bool _isSaving = false;

  /// Save the transaction to SQLite and close the screen.
  Future<void> _saveTransaction() async {
    if (_isSaving) return;

    final parsedAmount = double.tryParse(_amount.replaceAll(',', ''));
    if (parsedAmount == null || parsedAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('add.invalid_amount'))),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final selectedCat = _categories[_selectedCategoryIndex];
      final catId = selectedCat['id'] as String? ?? 'cat_unknown';

      if (widget.initialTransaction != null) {
        final tx = TransactionModel(
          id: widget.initialTransaction!.id,
          title: _note.isNotEmpty ? _note : (selectedCat['label'] as String? ?? 'Transaction'),
          amount: parsedAmount,
          type: _isExpense ? TransactionType.expense : TransactionType.income,
          categoryId: catId,
          date: selectedDate,
          note: _note,
          accountId: _accountId,
        );

        await DbHelper.instance.updateTransaction(tx);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.t('add.updated')),
              backgroundColor: AppColors.income,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        final tx = TransactionModel(
          title: _note.isNotEmpty ? _note : (selectedCat['label'] as String? ?? 'Transaction'),
          amount: parsedAmount,
          type: _isExpense ? TransactionType.expense : TransactionType.income,
          categoryId: catId,
          date: selectedDate,
          note: _note,
          accountId: _accountId,
        );

        await DbHelper.instance.insertTransaction(tx);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.t('add.saved')),
              backgroundColor: AppColors.income,
            ),
          );
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.t('add.save_failed', args: {'e': '$e'})),
            backgroundColor: AppColors.expense,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _selectedDate ??= DateTime.now();

    return PastelBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTypeSegmentSwitcher(),
                      const SizedBox(height: 12),
                      _buildAmountCard(),
                      if (_accounts.length > 1) ...[
                        const SizedBox(height: 14),
                        _buildAccountChips(),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        AppStrings.t('add.category'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildCategoryGrid(),
                    ],
                  ),
                ),
              ),
              _buildBottomPanel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final curDate = selectedDate;
    final now = DateTime.now();
    final isCustomDate = curDate.year != now.year ||
        curDate.month != now.month ||
        curDate.day != now.day;
    final editing = widget.initialTransaction != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: GlassCard(
              blur: false,
              radius: 15,
              padding: EdgeInsets.zero,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.onSurface,
                  size: 26,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.t(editing ? 'add.edit_title' : 'add.title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
          ),
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isCustomDate ? AppColors.accentSoft : AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCustomDate ? AppColors.accent : AppColors.borderStrong,
                  width: 1.1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StickerIcon('act_date', size: 18),
                  const SizedBox(width: 6),
                  Text(
                    _formatDateLabel(curDate),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSegmentSwitcher() {
    Widget seg(String labelKey, bool expense) {
      final selected = _isExpense == expense;
      final Color selBg = expense ? AppColors.peachSoftBorder : AppColors.accentSoft;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            if (_isExpense == expense) return;
            setState(() {
              _isExpense = expense;
              _selectedCategoryIndex = 0;
              _note = _categories[0]['label'] as String;
            });
          },
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(vertical: 11),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? selBg : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              AppStrings.t(labelKey),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: selected
                    ? (expense ? AppColors.expense : AppColors.accentOnSoft)
                    : AppColors.textMuted,
              ),
            ),
          ),
        ),
      );
    }

    return GlassCard(
      blur: false,
      radius: 20,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          seg('add.expense', true),
          seg('add.income', false),
        ],
      ),
    );
  }

  Widget _buildAmountCard() {
    final Color amountColor = _isExpense ? AppColors.expense : AppColors.income;
    final walletName = _accounts.isEmpty
        ? null
        : _accounts
            .firstWhere((a) => a.id == _accountId, orElse: () => _accounts.first)
            .name;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 52),
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.t('add.amount'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (walletName != null)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            walletName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accentOnSoft,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${AppFormatters.currencySymbol}$_displayAmount',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: amountColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _showEditNoteDialog,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurfaceAlt.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.edit_note_rounded,
                            size: 20, color: AppColors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        Text(
                          AppStrings.t('add.note_hint'),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 4,
          top: 0,
          child: ShibaMascot(pose: ShibaPose.peek, size: 84),
        ),
        Positioned(
          left: 96,
          top: 14,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderStrong),
            ),
            child: Text(
              AppStrings.t('add.how_much'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountChips() {
    return Row(
      children: [
        Text(
          AppStrings.t('add.wallet'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _accounts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final a = _accounts[i];
                final selected = a.id == _accountId;
                return GestureDetector(
                  onTap: () => setState(() => _accountId = a.id),
                  child: AnimatedContainer(
                    duration: AppMotion.fast,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.accentSoft
                          : AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: selected
                            ? AppColors.accent
                            : AppColors.borderStrong,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Text(
                      '${a.emoji} ${a.name}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.accentOnSoft
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryGrid() {
    final cats = _categories;
    return LayoutBuilder(
      builder: (context, c) {
        const perRow = 4;
        const gap = 8.0;
        final cellW = (c.maxWidth - gap * (perRow - 1)) / perRow;
        return Wrap(
          spacing: gap,
          runSpacing: 10,
          children: List.generate(cats.length, (index) {
            final cat = cats[index];
            final selected = _selectedCategoryIndex == index;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategoryIndex = index;
                  _note = cat['label'] as String;
                });
              },
              child: SizedBox(
                width: cellW,
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.accentSoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? AppColors.accent : Colors.transparent,
                      width: 1.6,
                    ),
                  ),
                  child: Column(
                    children: [
                      AnimatedScale(
                        duration: AppMotion.fast,
                        scale: selected ? 1.08 : 1.0,
                        child: StickerIcon.category(
                          cat['id'] as String,
                          size: 46,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cat['label'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected
                              ? AppColors.accentOnSoft
                              : AppColors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildBottomPanel() {
    final editing = widget.initialTransaction != null;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.accent,
        Color.lerp(AppColors.accent, const Color(0xFFE08A4A), 0.6)!,
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: GlassCard(
        blur: false,
        radius: 26,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildKeypad(),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _isSaving ? null : _saveTransaction,
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: _isSaving
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: AppColors.accentText,
                          strokeWidth: 2.4,
                        ),
                      )
                    : Text(
                        AppStrings.t(editing ? 'add.update' : 'add.save'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentText,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final rows = <List<String>>[
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      [AppFormatters.isIdr ? '000' : '.', '0', 'DEL'],
    ];
    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 6),
          Row(
            children: [for (final k in rows[r]) _buildKey(k)],
          ),
        ],
      ],
    );
  }

  Widget _buildKey(String label) {
    final isDel = label == 'DEL';
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: isDel ? AppColors.peachSoftBorder : AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _onKeyPress(label),
            onLongPress: isDel ? () => _onKeyPress('C') : null,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderStrong, width: 0.8),
              ),
              child: isDel
                  ? Icon(Icons.backspace_outlined,
                      size: 21, color: AppColors.expense)
                  : Text(
                      label,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onSurface,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
