import 'dart:typed_data';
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
import '../../widgets/sticker_icon.dart';
import '../../widgets/reactive_shiba.dart';
import '../../widgets/receipt_field.dart';
import '../../core/utils/haptics.dart';
import '../../core/logic/recurrence.dart';
import '../../models/recurring_model.dart';
import '../../widgets/sub_page.dart' show PillChoice;
import '../planning/categories_screen.dart' show showCategoryEditor;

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

  /// True selama nominal masih berupa saran otomatis (nominal terakhir kategori ini):
  /// angka pertama yang diketik akan menggantikannya, bukan ditambahkan di belakang.
  bool _amountIsSuggestion = false;

  /// Nominal terakhir per kategori ('expense|cat_coffee' -> 25000).
  final Map<String, double> _lastAmountByCat = {};

  /// Transaksi cepat: kombinasi tipe+kategori+nominal yang paling sering dicatat.
  List<_QuickTemplate> _templates = [];

  DateTime get selectedDate => _selectedDate ?? DateTime.now();

  Future<void> _loadAccounts() async {
    final accounts = await DbHelper.instance.getAccounts();
    final defaultId = await DbHelper.instance.getDefaultAccountId();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      final wanted = _accountId ?? defaultId;
      // (_accountId bisa berasal dari transaksi yang diedit atau dompet terakhir dipakai)
      _accountId = accounts.any((a) => a.id == wanted) ? wanted : defaultId;
    });
  }

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialTransaction?.accountId;
    _loadAccounts();
    _loadReceipt();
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

      final list = DefaultCategories.forType(expense: _isExpense, include: tx.categoryId);
      final idx = list.indexWhere((c) => c.id == tx.categoryId);
      if (idx != -1) {
        _selectedCategoryIndex = idx;
      }
    } else {
      _selectedDate = DateTime.now();
      _amount = '0';
      _note = _categories[0]['label'] as String;
      _loadSmartDefaults();
    }
  }

  String _typeKey(bool expense) => expense ? 'expense' : 'income';

  String _formatAmountInput(double v) {
    if (AppFormatters.isIdr) return v.round().toString();
    return (v % 1 == 0) ? v.toInt().toString() : v.toStringAsFixed(2);
  }

  /// Transaksi baru: pakai kategori & dompet terakhir, saran nominal dari riwayat,
  /// dan siapkan daftar transaksi cepat.
  Future<void> _loadSmartDefaults() async {
    try {
      final db = DbHelper.instance;
      final lastAccount = int.tryParse(await db.getSetting('last_account_id') ?? '');
      final lastCatExpense = await db.getSetting('last_category_expense');
      final history = await db.getAllTransactions(); // terbaru lebih dulu

      final cutoff = DateTime.now().subtract(const Duration(days: 90));
      final Map<String, int> counts = {};
      final Map<String, _QuickTemplate> byKey = {};
      for (final tx in history) {
        final type = tx.type == TransactionType.expense ? 'expense' : 'income';
        _lastAmountByCat.putIfAbsent('$type|${tx.categoryId}', () => tx.amount);
        if (tx.date.isBefore(cutoff)) continue;
        final key = '$type|${tx.categoryId}|${tx.amount}';
        counts[key] = (counts[key] ?? 0) + 1;
        byKey.putIfAbsent(
          key,
          () => _QuickTemplate(
            expense: type == 'expense',
            categoryId: tx.categoryId,
            amount: tx.amount,
          ),
        );
      }
      // Kategori yang sudah dihapus tidak ditawarkan lagi.
      final selectable = {
        for (final expense in [true, false])
          for (final c in DefaultCategories.forType(expense: expense)) c.id,
      };
      final top = counts.entries
          .where((e) => e.value >= 2 && selectable.contains(byKey[e.key]!.categoryId))
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      if (!mounted) return;
      setState(() {
        _templates = [for (final e in top.take(4)) byKey[e.key]!];
        if (lastAccount != null && _accounts.any((a) => a.id == lastAccount)) {
          _accountId = lastAccount;
        } else if (lastAccount != null && _accounts.isEmpty) {
          _accountId = lastAccount; // _loadAccounts akan memvalidasi
        }
        final idx = _categories.indexWhere((c) => c['id'] == lastCatExpense);
        if (_isExpense && idx != -1) _selectCategory(idx);
        _applySuggestedAmount();
      });
    } catch (_) {}
  }

  /// Isi nominal dengan nominal terakhir kategori terpilih, bila pengguna belum mengetik.
  void _applySuggestedAmount() {
    if (widget.initialTransaction != null) return;
    if (!_amountIsSuggestion && _amount != '0') return;
    final id = _categories[_selectedCategoryIndex]['id'] as String;
    final last = _lastAmountByCat['${_typeKey(_isExpense)}|$id'];
    if (last != null && last > 0) {
      _amount = _formatAmountInput(last);
      _amountIsSuggestion = true;
    } else if (_amountIsSuggestion) {
      _amount = '0';
      _amountIsSuggestion = false;
    }
  }

  /// Catatan masih bawaan (nama kategori), belum diketik sendiri.
  bool get _noteIsDefault =>
      _note.trim().isEmpty || _note == _categories[_selectedCategoryIndex]['label'];

  /// Memilih kategori (dan jenisnya) tanpa menghapus catatan yang sudah diketik sendiri.
  void _selectCategory(int index, {bool? expense}) {
    final replaceNote = _noteIsDefault;
    if (expense != null) _isExpense = expense;
    _selectedCategoryIndex = index;
    if (replaceNote) _note = _categories[index]['label'] as String;
  }

  void _applyTemplate(_QuickTemplate t) {
    Haptics.light();
    setState(() {
      final idx = DefaultCategories.forType(expense: t.expense)
          .indexWhere((c) => c.id == t.categoryId);
      _selectCategory(idx == -1 ? 0 : idx, expense: t.expense);
      _amount = _formatAmountInput(t.amount);
      _amountIsSuggestion = true;
    });
  }

  String get _displayAmount {
    if (AppFormatters.isIdr) {
      final parsed = double.tryParse(_amount) ?? 0;
      return NumberFormat('#,##0', 'id_ID').format(parsed.round());
    }
    return _amount;
  }

  List<Map<String, dynamic>> get _categories {
    final list = DefaultCategories.forType(
      expense: _isExpense,
      include: widget.initialTransaction?.categoryId,
    );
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

  /// Batas angka di depan koma, sama dengan kolom nominal lain ([RupiahInputFormatter]).
  static const int _maxDigits = 13;

  void _onKeyPress(String val) {
    Haptics.tap();
    final before = _amountIsSuggestion ? '0' : _amount;
    if (_amountIsSuggestion) {
      // Ketikan pertama menggantikan nominal saran.
      _amountIsSuggestion = false;
      if (val == 'DEL' || val == 'C' || val == '000' || val == '00' || val == '.') {
        setState(() => _amount = '0');
        if (val != '.') return;
      } else {
        _amount = '0';
      }
    }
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
      if (_amount.split('.').first.length > _maxDigits) _amount = before;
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

  /// Frekuensi bila transaksi baru ini juga dijadikan transaksi berulang (null = sekali saja).
  RecurringFrequency? _repeat;

  Uint8List? _receipt;
  bool _receiptChanged = false;

  Future<void> _loadReceipt() async {
    final id = widget.initialTransaction?.id;
    if (id == null) return;
    final image = await DbHelper.instance.getReceipt(id);
    // Jangan menimpa foto yang sudah dipilih selagi memuat.
    if (mounted && !_receiptChanged) setState(() => _receipt = image);
  }

  Future<void> _addCategory() async {
    final created = await showCategoryEditor(context, isExpense: _isExpense);
    if (created == null || !mounted) return;
    setState(() {
      final idx = DefaultCategories.forType(
        expense: created.isExpense,
        include: widget.initialTransaction?.categoryId,
      ).indexWhere((c) => c.id == created.id);
      if (idx != -1) _selectCategory(idx, expense: created.isExpense);
    });
  }

  /// Menyimpan jadwal berulang yang mulai setelah tanggal transaksi ini.
  Future<void> _saveRepeat(TransactionModel tx) async {
    final repeat = _repeat;
    if (repeat == null) return;
    await DbHelper.instance.saveRecurring(
      RecurringModel(
        title: tx.title,
        amount: tx.amount,
        type: tx.type,
        categoryId: tx.categoryId,
        accountId: tx.accountId,
        frequency: repeat,
        nextDate: Recurrence.next(tx.date, repeat, tx.date.day),
        anchorDay: tx.date.day,
      ),
    );
  }

  Widget _buildRepeatPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t('add.repeat'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PillChoice(
              label: AppStrings.t('add.repeat_none'),
              selected: _repeat == null,
              onTap: () => setState(() => _repeat = null),
            ),
            for (final f in RecurringFrequency.values)
              PillChoice(
                label: AppStrings.t('rec.${f.name}'),
                selected: _repeat == f,
                onTap: () => setState(() => _repeat = f),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _rememberChoices(String catId) async {
    Haptics.success();
    try {
      await DbHelper.instance.setSetting('last_category_${_typeKey(_isExpense)}', catId);
      if (_accountId != null) {
        await DbHelper.instance.setSetting('last_account_id', '$_accountId');
      }
    } catch (_) {}
  }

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
        final old = widget.initialTransaction!;
        // Catatan yang tidak disentuh dibiarkan, supaya judul seperti "Top-up: Laptop" tidak hilang.
        final untouched = _note == ((old.note ?? '').isNotEmpty ? old.note! : old.title);
        final tx = TransactionModel(
          id: old.id,
          title: untouched
              ? old.title
              : (_note.isNotEmpty ? _note : (selectedCat['label'] as String? ?? '')),
          amount: parsedAmount,
          type: _isExpense ? TransactionType.expense : TransactionType.income,
          categoryId: catId,
          date: selectedDate,
          note: untouched ? old.note : _note,
          accountId: _accountId,
        );

        await DbHelper.instance.updateTransaction(tx);
        if (_receiptChanged) await DbHelper.instance.setReceipt(tx.id!, _receipt);
        await _rememberChoices(catId);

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
          title: _note.isNotEmpty ? _note : (selectedCat['label'] as String? ?? ''),
          amount: parsedAmount,
          type: _isExpense ? TransactionType.expense : TransactionType.income,
          categoryId: catId,
          date: selectedDate,
          note: _note,
          accountId: _accountId,
        );

        final id = await DbHelper.instance.insertTransaction(tx);
        if (_receipt != null) await DbHelper.instance.setReceipt(id, _receipt);
        await _saveRepeat(tx);
        await _rememberChoices(catId);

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
                      if (_templates.isNotEmpty &&
                          widget.initialTransaction == null) ...[
                        const SizedBox(height: 14),
                        _buildQuickTemplates(),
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
                      if (widget.initialTransaction == null) ...[
                        const SizedBox(height: 16),
                        _buildRepeatPicker(),
                      ],
                      const SizedBox(height: 16),
                      ReceiptField(
                        image: _receipt,
                        onChanged: (image) => setState(() {
                          _receipt = image;
                          _receiptChanged = true;
                        }),
                      ),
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
            Haptics.tap();
            setState(() {
              _selectCategory(0, expense: expense);
              _applySuggestedAmount();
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
          // Cakar shiba hanya menyentuh tepi kartu, tidak sampai ke tulisan "Nominal".
          padding: const EdgeInsets.only(top: 68),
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
          child: const ReactiveShiba(pose: ShibaPose.peek, size: 84),
        ),
        Positioned(
          left: 96,
          top: 24,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StickerIcon.emoji(a.emoji, size: 20, bare: true),
                        const SizedBox(width: 6),
                        Text(
                          a.name,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.accentOnSoft
                                : AppColors.onSurface,
                          ),
                        ),
                      ],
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

  Widget _buildQuickTemplates() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t('add.quick'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _templates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final t = _templates[i];
              return GlassCard(
                blur: false,
                radius: 22,
                padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
                onTap: () => _applyTemplate(t),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StickerIcon.category(t.categoryId, size: 32),
                    const SizedBox(width: 8),
                    Text(
                      '${AppStrings.category(t.categoryId)} · ${AppFormatters.formatCompact(t.amount)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: t.expense ? AppColors.onSurface : AppColors.income,
                      ),
                    ),
                  ],
                ),
              );
            },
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
          children: List.generate(cats.length + 1, (index) {
            if (index == cats.length) return _buildAddCategoryTile(cellW);
            final cat = cats[index];
            final selected = _selectedCategoryIndex == index;
            return GestureDetector(
              onTap: () {
                Haptics.tap();
                setState(() {
                  _selectCategory(index);
                  _applySuggestedAmount();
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

  Widget _buildAddCategoryTile(double width) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: _addCategory,
        child: SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9.6),
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderStrong, width: 1.6),
                  ),
                  child: Icon(Icons.add_rounded, color: AppColors.accentOnSoft),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t('add.new_category'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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

/// Satu transaksi cepat (dari riwayat yang sering diulang).
class _QuickTemplate {
  const _QuickTemplate({
    required this.expense,
    required this.categoryId,
    required this.amount,
  });

  final bool expense;
  final String categoryId;
  final double amount;
}
